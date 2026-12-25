-- Admin boleh menghapus peserta. Jalankan SATU KALI.
begin;
grant delete on public.event_registrations to authenticated;
create policy "admin hapus pendaftaran" on public.event_registrations
  for delete to authenticated using (public.is_admin());
commit;
select 'hapus peserta siap' as hasil;
