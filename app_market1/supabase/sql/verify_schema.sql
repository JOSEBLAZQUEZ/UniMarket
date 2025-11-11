-- Verify UniMarket DB schema: tables, columns, RLS, policies, constraints, storage
-- Run this in Supabase SQL Editor. Copy results and share if something looks off.

-- 1) Tables exist?
select 
  to_regclass('public.users')    as users_table,
  to_regclass('public.products') as products_table,
  to_regclass('public.chats')    as chats_table,
  to_regclass('public.messages') as messages_table,
  to_regclass('public.profiles') as profiles_table;

-- 2) Columns per table (name + type)
select 'users' as table, column_name, data_type
from information_schema.columns
where table_schema='public' and table_name='users'
union all
select 'products' as table, column_name, data_type
from information_schema.columns
where table_schema='public' and table_name='products'
union all
select 'chats' as table, column_name, data_type
from information_schema.columns
where table_schema='public' and table_name='chats'
union all
select 'messages' as table, column_name, data_type
from information_schema.columns
where table_schema='public' and table_name='messages'
union all
select 'profiles' as table, column_name, data_type
from information_schema.columns
where table_schema='public' and table_name='profiles'
order by table, column_name;

-- 3) RLS enabled?
select n.nspname as schema, c.relname as table, c.relrowsecurity as rls_enabled
from pg_class c
join pg_namespace n on n.oid = c.relnamespace
where n.nspname = 'public' and c.relname in ('users','products','chats','messages','profiles')
order by c.relname;

-- 4) Policies by table
select schemaname, tablename, policyname, cmd, roles, qual, with_check
from pg_policies
where schemaname='public' and tablename in ('users','products','chats','messages','profiles')
order by tablename, policyname;

-- 5) Primary/Unique/Foreign Key constraints highlights
select 
  c.conname,
  t.relname as table_name,
  c.contype,
  pg_get_constraintdef(c.oid) as definition
from pg_constraint c
join pg_class t on t.oid = c.conrelid
join pg_namespace n on n.oid = t.relnamespace
where n.nspname='public' and t.relname in ('users','products','chats','messages','profiles')
order by t.relname, c.contype;

-- 6) Triggers (updated_at helpers)
select t.tgname, c.relname as table_name
from pg_trigger t
join pg_class c on c.oid = t.tgrelid
join pg_namespace n on n.oid = c.relnamespace
where n.nspname='public' and c.relname in ('users','products','chats','messages','profiles')
order by c.relname, t.tgname;

-- 7) Products condition CHECK constraints (expected: new|like_new|good|fair)
select conname, pg_get_constraintdef(oid) as definition
from pg_constraint
where conrelid = 'public.products'::regclass and contype = 'c';

-- 8) Storage bucket 'avatars' and its policies (for profile photos)
select id, name, public from storage.buckets where id='avatars';
select schemaname, tablename, policyname, cmd, roles, qual, with_check
from pg_policies
where schemaname='storage' and tablename='objects' and policyname ilike 'avatars%'
order by policyname;

-- 9) Optional quick counts (sanity)
select 'users' as table, count(*) from public.users
union all select 'products', count(*) from public.products
union all select 'chats', count(*) from public.chats
union all select 'messages', count(*) from public.messages;
