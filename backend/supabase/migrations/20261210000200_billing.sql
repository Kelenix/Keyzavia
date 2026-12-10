-- Purchases and ad rewards (Inc-9, ADR-043, ADR-044, ADR-046, ADR-047). The Edge Functions check the store or
-- AdMob first, then record the result here in one transaction. Only the service role may call
-- these functions: nobody can grant themselves a right through the API.

-- A verified one-time purchase: recorded once per purchase token, with its rights. Returns the
-- purchase id. Raises `unknown_product`, `product_mismatch` or `purchase_revoked`. Without a
-- price from the store, the product's reference price is kept (`price_source` says which).
create function public.billing_record_purchase(
  p_user uuid,
  p_product text,
  p_token_hash text,
  p_order_id text,
  p_purchased_at timestamptz,
  p_environment public.billing_environment,
  p_price_micros bigint,
  p_currency text,
  p_price_source text
) returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  product public.products;
  purchase public.purchases;
begin
  select * into product from public.products
  where store_product_id = p_product and is_active and type = 'one_time';
  if not found then
    raise exception 'unknown_product' using errcode = 'P0002';
  end if;

  insert into public.purchases (
    user_id, product_id, purchase_token_hash, order_id, state, purchased_at, environment,
    price_micros, currency, price_source
  ) values (
    p_user, product.id, p_token_hash, p_order_id, 'purchased', p_purchased_at, p_environment,
    coalesce(p_price_micros, product.reference_price_micros),
    coalesce(p_currency, product.reference_currency), p_price_source
  ) on conflict (purchase_token_hash) do nothing;

  select * into purchase from public.purchases where purchase_token_hash = p_token_hash for update;
  if purchase.product_id <> product.id then
    raise exception 'product_mismatch' using errcode = 'P0001';
  end if;
  if purchase.state <> 'purchased' then
    raise exception 'purchase_revoked' using errcode = 'P0001';
  end if;
  if purchase.user_id is distinct from p_user then
    -- Google Play gives a purchase token only to the Google account that owns the purchase: the
    -- purchase follows that account to its new installation (reinstall, new phone).
    update public.purchases set user_id = p_user where id = purchase.id;
    update public.entitlements set user_id = p_user where purchase_id = purchase.id;
  end if;

  insert into public.entitlements (
    user_id, scope, theme_id, sticker_pack_id, font_id, sound_id, source, purchase_id
  )
  select p_user, 'content'::public.entitlement_scope, i.theme_id, i.sticker_pack_id, i.font_id, i.sound_id,
    'purchase'::public.entitlement_source, purchase.id
  from public.product_items i
  where i.product_id = product.id and product.kind = 'content'
  union all
  select p_user, 'remove_ads', null, null, null, null, 'purchase', purchase.id
  where product.kind = 'remove_ads'
  on conflict do nothing;
  return purchase.id;
end;
$$;

-- A rewarded video verified by AdMob (SSV): one theme for `rewards.durationHours`, at most
-- `rewards.dailyLimit` per rolling 24 hours (H7). Idempotent on the AdMob transaction id.
-- Returns the outcome (`granted`, `duplicate`, `limit_reached`, `not_eligible`, `unknown_user`)
-- and, when the theme is unlocked, until when.
create function public.billing_record_reward(
  p_user uuid,
  p_transaction text,
  p_theme text,
  p_environment public.billing_environment
) returns table (outcome text, expires_at timestamptz)
language plpgsql
security definer
set search_path = ''
as $$
declare
  settings jsonb;
  theme_id uuid;
  reward public.ad_rewards;
begin
  select r.expires_at into expires_at from public.ad_rewards r where r.transaction_id = p_transaction;
  if found then
    outcome := 'duplicate';
    return next;
    return;
  end if;
  if not exists (select 1 from auth.users u where u.id = p_user) then
    outcome := 'unknown_user';
    return next;
    return;
  end if;
  select t.id into theme_id from public.themes t
  where t.slug = p_theme and t.status = 'published' and t.access_type = 'premium' and t.reward_eligible
    and (t.published_at is null or t.published_at <= now());
  if theme_id is null then
    outcome := 'not_eligible';
    return next;
    return;
  end if;

  -- One reward at a time per user, so that two videos at once cannot pass the daily limit.
  perform pg_advisory_xact_lock(hashtextextended('reward:' || p_user::text, 0));
  select value into settings from public.app_settings where key = 'rewards';
  if (select count(*) from public.ad_rewards r
      where r.user_id = p_user and r.verified_at > now() - interval '24 hours')
     >= coalesce((settings ->> 'dailyLimit')::int, 3) then
    outcome := 'limit_reached';
    return next;
    return;
  end if;

  insert into public.ad_rewards (user_id, transaction_id, theme_id, verified_at, expires_at, environment)
  values (
    p_user, p_transaction, theme_id, now(),
    now() + make_interval(hours => coalesce((settings ->> 'durationHours')::int, 24)), p_environment
  )
  on conflict (transaction_id) do nothing
  returning * into reward;
  if reward.id is null then
    -- The same transaction, recorded meanwhile by a retry of AdMob.
    select r.expires_at into expires_at from public.ad_rewards r where r.transaction_id = p_transaction;
    outcome := 'duplicate';
    return next;
    return;
  end if;
  insert into public.entitlements (user_id, scope, theme_id, source, ad_reward_id, starts_at, ends_at)
  values (p_user, 'content', theme_id, 'reward', reward.id, reward.verified_at, reward.expires_at);
  outcome := 'granted';
  expires_at := reward.expires_at;
  return next;
end;
$$;

revoke all on function public.billing_record_purchase(uuid, text, text, text, timestamptz, public.billing_environment, bigint, text, text)
  from public, anon, authenticated;
revoke all on function public.billing_record_reward(uuid, text, text, public.billing_environment)
  from public, anon, authenticated;
grant execute on function public.billing_record_purchase(uuid, text, text, text, timestamptz, public.billing_environment, bigint, text, text)
  to service_role;
grant execute on function public.billing_record_reward(uuid, text, text, public.billing_environment)
  to service_role;
