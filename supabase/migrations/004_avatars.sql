-- =====================================================================
-- HMS v1.3 — ຮູບໂປຣໄຟລ໌ (Avatar)
-- ແລ່ນໄຟລ໌ນີ້ໃນ Supabase → SQL Editor ເທື່ອດຽວ (ແລ່ນຊ້ຳໄດ້ ບໍ່ເສຍຫາຍ)
-- =====================================================================

-- 1) ບ່ອນເກັບຮູບ: ເບິ່ງໄດ້ທຸກຄົນ, ໄຟລ໌ລະບໍ່ເກີນ 1 MB, ຮັບສະເພາະຮູບ
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('avatars', 'avatars', true, 1048576, array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update
  set public = excluded.public,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- 2) ແຕ່ລະຄົນອັບ/ລຶບໄດ້ສະເພາະໂຟນເດີຂອງຕົນເອງ:  avatars/<user_id>/...
drop policy if exists "avatars_select_own" on storage.objects;
drop policy if exists "avatars_insert_own" on storage.objects;
drop policy if exists "avatars_update_own" on storage.objects;
drop policy if exists "avatars_delete_own" on storage.objects;

create policy "avatars_select_own" on storage.objects
  for select to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);

create policy "avatars_insert_own" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);

create policy "avatars_update_own" on storage.objects
  for update to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text)
  with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);

create policy "avatars_delete_own" on storage.objects
  for delete to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);

-- 3) ອະນຸຍາດໃຫ້ avatar_url ເປັນລິ້ງຈາກບ່ອນເກັບຮູບຂອງເຮົາເທົ່ານັ້ນ
alter table public.profiles drop constraint if exists profiles_avatar_url_check;
alter table public.profiles add constraint profiles_avatar_url_check
  check (avatar_url is null
         or avatar_url ~ '^https://[a-z0-9]+\.supabase\.co/storage/v1/object/public/avatars/');

-- 4) ກວດ: ຄວນເຫັນ 1 ແຖວ  avatars | true
select id, public from storage.buckets where id = 'avatars';
