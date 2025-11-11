-- Align public.users columns with app expectations and refresh PostgREST schema cache
-- Apply in Supabase SQL editor or via supabase CLI

-- Ensure table exists (created in 20251022_create_users_table.sql)
-- Add missing columns if they don't exist
alter table if exists public.users add column if not exists description text;
alter table if exists public.users add column if not exists phone text;
alter table if exists public.users add column if not exists avatar_url text;
alter table if exists public.users add column if not exists email text;
alter table if exists public.users add column if not exists username text;
alter table if exists public.users add column if not exists rating numeric check (rating >= 0 and rating <= 5) default 0;
alter table if exists public.users add column if not exists active_listings integer default 0;
alter table if exists public.users add column if not exists created_at timestamptz not null default timezone('utc'::text, now());
alter table if exists public.users add column if not exists updated_at timestamptz not null default timezone('utc'::text, now());

-- Ensure updated_at trigger exists
create or replace function public.set_updated_at()
returns trigger as $$
begin
  new.updated_at = timezone('utc'::text, now());
  return new;
end;
$$ language plpgsql;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_trigger WHERE tgname = 'users_set_updated_at'
  ) THEN
    CREATE TRIGGER users_set_updated_at
      BEFORE UPDATE ON public.users
      FOR EACH ROW EXECUTE PROCEDURE public.set_updated_at();
  END IF;
END$$;

-- Enable RLS just in case it's not already enabled
alter table if exists public.users enable row level security;

-- Ask PostgREST to reload its schema cache so new columns are visible immediately
NOTIFY pgrst, 'reload schema';
