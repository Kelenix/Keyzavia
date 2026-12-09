-- Scheduled jobs with pg_cron (plan §2.2: no separate worker container).

create extension if not exists pg_cron;

-- Scheduled publication (§15.3): a theme or notification goes live at its publication date.
select cron.schedule('publish-scheduled-content', '* * * * *', $$
  update public.themes set status = 'published' where status = 'scheduled' and published_at <= now();
  update public.notifications set status = 'published' where status = 'scheduled' and published_at <= now();
$$);

-- A canceled subscription ends at its expiry date (its entitlement already carries that date).
select cron.schedule('expire-canceled-subscriptions', '*/15 * * * *', $$
  update public.subscriptions set state = 'expired', last_event = 'expired', last_event_at = now()
  where state = 'canceled' and expires_at <= now();
$$);

-- Statistics retention: 13 months.
select cron.schedule('purge-old-statistics', '30 3 * * *', $$
  delete from public.analytics_events where occurred_at < now() - interval '13 months';
$$);
