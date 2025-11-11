-- Ensure public.users has full_name column and refresh PostgREST schema cache
alter table if exists public.users add column if not exists full_name text;

-- Optional: make sure created_at/updated_at exist
alter table if exists public.users add column if not exists created_at timestamptz not null default timezone('utc'::text, now());
alter table if exists public.users add column if not exists updated_at timestamptz not null default timezone('utc'::text, now());

-- Keep updated_at in sync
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

-- Reload PostgREST schema cache so new column is visible immediately
NOTIFY pgrst, 'reload schema';
