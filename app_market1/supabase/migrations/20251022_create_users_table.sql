-- Create public.users table to store app profile data separate from auth.users
-- Run this via Supabase SQL editor or supabase CLI migrations

create table if not exists public.users (
  id uuid primary key references auth.users(id) on delete cascade,
  email text unique,
  username text unique,
  full_name text,
  phone text,
  avatar_url text,
  description text,
  rating numeric check (rating >= 0 and rating <= 5) default 0,
  active_listings integer default 0,
  created_at timestamptz not null default timezone('utc'::text, now()),
  updated_at timestamptz not null default timezone('utc'::text, now())
);

-- Keep updated_at current
create or replace function public.set_updated_at()
returns trigger as $$
begin
  new.updated_at = timezone('utc'::text, now());
  return new;
end;
$$ language plpgsql;

-- Trigger for updated_at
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

-- Enable Row Level Security
alter table public.users enable row level security;
