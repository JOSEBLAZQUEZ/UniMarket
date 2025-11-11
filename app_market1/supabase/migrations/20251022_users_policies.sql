-- Policies for public.users to allow authenticated users to manage their own profile
-- NOTE: Run this migration on your Supabase project (SQL editor or supabase CLI)

-- Enable Row Level Security
alter table if exists public.users enable row level security;

-- Policy helpers: create only if not exists
-- Insert policy: allow inserting a row where new.id = auth.uid()
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'users' AND policyname = 'users_insert_own'
  ) THEN
    CREATE POLICY users_insert_own
      ON public.users
      FOR INSERT
      TO authenticated
      WITH CHECK ( auth.uid() = id );
  END IF;
END$$;

-- Update policy: allow updating rows where id = auth.uid()
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'users' AND policyname = 'users_update_own'
  ) THEN
    CREATE POLICY users_update_own
      ON public.users
      FOR UPDATE
      TO authenticated
      USING ( auth.uid() = id )
      WITH CHECK ( auth.uid() = id );
  END IF;
END$$;

-- Select policy: allow selecting own row
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE schemaname = 'public' AND tablename = 'users' AND policyname = 'users_select_own'
  ) THEN
    CREATE POLICY users_select_own
      ON public.users
      FOR SELECT
      TO authenticated
      USING ( auth.uid() = id );
  END IF;
END$$;

-- Optional: uncomment to allow public read of limited fields (careful with privacy)
-- CREATE POLICY users_select_public
--   ON public.users
--   FOR SELECT
--   TO anon
--   USING ( true );
