-- =====================================================================
-- PartPulse — 0004 Storage bucket for business documents + scheduled jobs
-- =====================================================================

-- Private bucket. Files live at  vendor-docs/<user_id>/<timestamp>_<name>
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('vendor-docs', 'vendor-docs', false, 10485760,
        array['application/pdf', 'image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do nothing;

create policy vendor_docs_upload on storage.objects for insert to authenticated
  with check (bucket_id = 'vendor-docs' and (storage.foldername(name))[1] = auth.uid()::text);

create policy vendor_docs_read on storage.objects for select to authenticated
  using (bucket_id = 'vendor-docs'
         and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin()));

-- pg_cron: expire bids/requests/tokens every 10 minutes.
-- (Enable "pg_cron" under Database > Extensions in Supabase first.)
do $$
begin
  create extension if not exists pg_cron;
  perform cron.schedule('partpulse-expire-stale', '*/10 * * * *', 'select public.expire_stale()');
exception when others then
  raise notice 'pg_cron not available here (%). Schedule public.expire_stale() manually.', sqlerrm;
end $$;
