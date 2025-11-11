-- Check if table public.users exists
select to_regclass('public.users') as users_table;

-- List columns and types for public.users
select column_name, data_type
from information_schema.columns
where table_schema = 'public' and table_name = 'users'
order by ordinal_position;

-- Check if RLS is enabled on public.users
select n.nspname as schema, c.relname as table, c.relrowsecurity as rls_enabled
from pg_class c
join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public' and c.relname = 'users';

-- List policies on public.users
select schemaname, tablename, policyname, cmd, roles, qual, with_check
from pg_policies
where schemaname = 'public' and tablename = 'users';

-- Optional: add missing columns (idempotent)
-- alter table if exists public.users add column if not exists description text;
-- NOTIFY pgrst, 'reload schema';
