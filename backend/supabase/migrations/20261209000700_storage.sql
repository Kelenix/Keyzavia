-- File storage (plan §3.3): a public bucket for catalog images, a private bucket for
-- downloadable content served through short-lived signed URLs after an entitlement check.
-- Users never upload anything (photos stay on the phone, §19).

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values
  ('catalog', 'catalog', true, 5242880, array['image/png', 'image/webp', 'image/jpeg', 'application/json']),
  ('content', 'content', false, 20971520, array[
    'image/png', 'image/webp', 'image/jpeg', 'font/ttf', 'font/otf', 'audio/wav', 'audio/ogg'
  ])
on conflict (id) do update set
  public = excluded.public,
  file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

create policy "Everyone lists catalog files" on storage.objects
  for select to anon, authenticated using (bucket_id = 'catalog');
create policy "Admins read content files" on storage.objects
  for select to authenticated using (bucket_id = 'content' and private.is_admin_aal2());
create policy "Admins upload files" on storage.objects
  for insert to authenticated with check (bucket_id in ('catalog', 'content') and private.is_admin_aal2());
create policy "Admins update files" on storage.objects
  for update to authenticated using (bucket_id in ('catalog', 'content') and private.is_admin_aal2());
create policy "Admins delete files" on storage.objects
  for delete to authenticated using (bucket_id in ('catalog', 'content') and private.is_admin_aal2());
