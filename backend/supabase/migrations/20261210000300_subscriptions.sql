-- Keyzavia Plus subscriptions and Google Play notifications (Inc-10, ADR-048, ADR-049). The Edge
-- Functions read the state from Google Play first, then record it here in one transaction. Only
-- the service role may call these functions: nobody can grant themselves a right through the API.

-- The state Google Play gives for a subscription purchase token: recorded once per token, then
-- kept up to date with its `plus` right and the event that changed it.
-- [p_user] is the caller when the app has the token checked, null for a notification: the owner
-- is then the one already known for this token, or for the token it replaces (resubscription).
-- [p_event] null: the first check of a subscription that grants access records its purchase, a
-- later one only updates the state.
-- Returns the subscription id, or null when no user is known yet (the app will have the token
-- checked). Raises `unknown_product` or `product_mismatch`.
create function public.billing_record_subscription(
  p_user uuid,
  p_product text,
  p_token_hash text,
  p_linked_token_hash text,
  p_order_id text,
  p_state public.subscription_state,
  p_auto_renewing boolean,
  p_started_at timestamptz,
  p_expires_at timestamptz,
  p_event text,
  p_notification_id text,
  p_environment public.billing_environment
) returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  product public.products;
  known public.subscriptions;
  sub public.subscriptions;
  holder uuid;
  new_state public.subscription_state := p_state;
  new_event text := p_event;
  paid boolean;
begin
  select * into product from public.products
  where store_product_id = p_product and type = 'subscription' and kind = 'plus';
  if not found then
    raise exception 'unknown_product' using errcode = 'P0002';
  end if;

  select * into known from public.subscriptions where purchase_token_hash = p_token_hash for update;
  if found then
    if known.product_id <> product.id then
      raise exception 'product_mismatch' using errcode = 'P0001';
    end if;
    holder := coalesce(p_user, known.user_id);
    -- Google Play shows a revoked subscription as expired: it stays revoked.
    if known.state = 'revoked' then
      new_state := 'revoked';
    end if;
  else
    holder := coalesce(p_user, (
      select user_id from public.subscriptions where purchase_token_hash = p_linked_token_hash
    ));
    if holder is null then
      return null;
    end if;
    if new_event is null and new_state in ('active', 'grace_period', 'canceled') then
      new_event := 'purchased';
    end if;
  end if;

  insert into public.subscriptions as s (
    user_id, product_id, purchase_token_hash, latest_order_id, state, auto_renewing, started_at,
    expires_at, canceled_at, last_event, last_event_at, environment
  ) values (
    holder, product.id, p_token_hash, p_order_id, new_state, p_auto_renewing, p_started_at,
    p_expires_at, case when new_state = 'canceled' then now() end, new_event,
    case when new_event is not null then now() end, p_environment
  )
  on conflict (purchase_token_hash) do update set
    user_id = excluded.user_id,
    latest_order_id = coalesce(excluded.latest_order_id, s.latest_order_id),
    state = excluded.state,
    auto_renewing = excluded.auto_renewing,
    -- A pending purchase starts when it is paid.
    started_at = case when s.state = 'pending' then excluded.started_at else s.started_at end,
    expires_at = excluded.expires_at,
    canceled_at = case
      when excluded.state = 'canceled' then coalesce(s.canceled_at, now())
      when excluded.auto_renewing then null
      else s.canceled_at
    end,
    last_event = coalesce(excluded.last_event, s.last_event),
    last_event_at = coalesce(excluded.last_event_at, s.last_event_at)
  returning * into sub;

  if sub.user_id is not null then
    if sub.state in ('active', 'grace_period', 'canceled') then
      insert into public.entitlements (user_id, scope, source, subscription_id, starts_at, ends_at)
      values (sub.user_id, 'plus', 'subscription', sub.id, sub.started_at, sub.expires_at)
      on conflict (subscription_id) where subscription_id is not null do update set
        user_id = excluded.user_id, starts_at = excluded.starts_at, ends_at = excluded.ends_at;
    else
      update public.entitlements set
        user_id = sub.user_id,
        ends_at = case when ends_at > now() and starts_at < now() then now() else ends_at end,
        revoked_at = case when sub.state = 'revoked' then coalesce(revoked_at, now()) else revoked_at end
      where subscription_id = sub.id;
    end if;
  end if;

  if new_event is not null then
    -- A payment carries its order number, which makes it unique; other events, the notification's.
    paid := new_event in ('purchased', 'renewed', 'recovered');
    insert into public.subscription_events (
      subscription_id, event_type, order_id, price_micros, currency, price_source, notification_id,
      occurred_at, environment
    ) values (
      sub.id, new_event,
      case when paid then p_order_id end,
      case when paid then product.reference_price_micros end,
      case when paid then product.reference_currency end,
      case when paid then case when p_environment = 'mock' then 'mock' else 'reference' end end,
      p_notification_id, now(), p_environment
    ) on conflict do nothing;
  end if;
  return sub.id;
end;
$$;

-- A purchase Google Play voided (refund, chargeback or revocation), one-time or subscription: it
-- is marked so and its rights are revoked. Returns 'purchase', 'subscription' or null (unknown).
create function public.billing_record_voided(p_token_hash text, p_notification_id text)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  target uuid;
  env public.billing_environment;
begin
  update public.purchases set state = 'refunded', refunded_at = coalesce(refunded_at, now())
  where purchase_token_hash = p_token_hash
  returning id into target;
  if found then
    update public.entitlements set revoked_at = now() where purchase_id = target and revoked_at is null;
    return 'purchase';
  end if;

  update public.subscriptions as s set
    state = 'revoked', auto_renewing = false, last_event = 'revoked', last_event_at = now()
  where purchase_token_hash = p_token_hash
  returning s.id, s.environment into target, env;
  if found then
    update public.entitlements set revoked_at = now() where subscription_id = target and revoked_at is null;
    insert into public.subscription_events (subscription_id, event_type, notification_id, occurred_at, environment)
    values (target, 'revoked', p_notification_id, now(), env)
    on conflict do nothing;
    return 'subscription';
  end if;
  return null;
end;
$$;

revoke all on function public.billing_record_subscription(uuid, text, text, text, text, public.subscription_state, boolean, timestamptz, timestamptz, text, text, public.billing_environment)
  from public, anon, authenticated;
revoke all on function public.billing_record_voided(text, text) from public, anon, authenticated;
grant execute on function public.billing_record_subscription(uuid, text, text, text, text, public.subscription_state, boolean, timestamptz, timestamptz, text, text, public.billing_environment)
  to service_role;
grant execute on function public.billing_record_voided(text, text) to service_role;
