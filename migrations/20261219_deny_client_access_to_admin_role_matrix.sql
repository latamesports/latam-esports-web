-- Explicit deny-all RLS policy for the internal role-permission matrix.
-- No browser role should read or write this table directly.
drop policy if exists admin_role_permissions_deny_all on public.admin_role_permissions;
create policy admin_role_permissions_deny_all on public.admin_role_permissions
for all to anon, authenticated using (false) with check (false);
