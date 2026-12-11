-- Store review access (ADR-062). Google Play's reviewers can neither pay nor read an e-mail: one
-- account is kept for them, opened by the `review-access` Edge Function with a fixed code, and
-- holds every paid content as test purchases. Only the service role may call this function.

-- Gives [p_user] Keyzavia Plus for a year and every one-time product on sale, recorded in the
-- `test` environment so that they never count as sales. Called at each sign-in: a product added
-- since is covered, and Keyzavia Plus is extended.
create function public.review_access_grant(p_user uuid) returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  product public.products;
  token_hash text;
begin
  for product in select * from public.products where is_active loop
    token_hash := encode(sha256(convert_to('review-access:' || product.id, 'UTF8')), 'hex');
    if product.type = 'subscription' then
      perform public.billing_record_subscription(
        p_user, product.store_product_id, token_hash, null, null, 'active', false, now(),
        now() + interval '1 year', null, null, 'test'
      );
    else
      perform public.billing_record_purchase(
        p_user, product.store_product_id, token_hash, null, now(), 'test', null, null, 'reference'
      );
    end if;
  end loop;
end;
$$;

revoke all on function public.review_access_grant(uuid) from public, anon, authenticated;
grant execute on function public.review_access_grant(uuid) to service_role;
