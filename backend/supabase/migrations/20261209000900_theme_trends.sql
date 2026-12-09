-- Trending themes (INTAKE §8.2): the most downloaded live themes of the last days.
-- Downloads are private rows (each user only reads their own); only these totals leave the base.
create function public.theme_trends(days int default 7)
returns table (theme_id uuid, recent_downloads bigint)
language sql
stable
security definer
set search_path = ''
as $$
  select d.theme_id, count(*) as recent_downloads
  from public.downloads d
  join public.themes t on t.id = d.theme_id
  where d.created_at > now() - make_interval(days => least(greatest(days, 1), 90))
    and private.is_live(t.status, t.published_at)
  group by d.theme_id
  order by recent_downloads desc, d.theme_id
  limit 50;
$$;

revoke all on function public.theme_trends(int) from public, anon, authenticated, service_role;
grant execute on function public.theme_trends(int) to anon, authenticated, service_role;
