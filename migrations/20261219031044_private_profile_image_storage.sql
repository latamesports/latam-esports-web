update storage.buckets set public = false where id = 'avatars';

drop policy if exists "Public can read profile images listed in directory" on storage.objects;
create policy "Public can read profile images listed in directory"
on storage.objects
for select
to anon, authenticated
using (
  bucket_id = 'avatars'
  and exists (
    select 1
    from public.player_directory_public d
    where d.id::text = (storage.foldername(name))[1]
  )
);
