-- Create or update policies for Storage bucket 'avatars'
-- 1) Create the bucket from the Supabase Dashboard (Storage > Create bucket > id: avatars)
-- 2) Apply these policies on storage.objects

-- Allow public read of files in the 'avatars' bucket
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE schemaname = 'storage' AND tablename = 'objects' AND policyname = 'avatars_public_read'
  ) THEN
    CREATE POLICY avatars_public_read
      ON storage.objects
      FOR SELECT
      TO public
      USING ( bucket_id = 'avatars' );
  END IF;
END$$;

-- Allow authenticated users to upload into a folder matching their user id
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE schemaname = 'storage' AND tablename = 'objects' AND policyname = 'avatars_user_write_own_folder'
  ) THEN
    CREATE POLICY avatars_user_write_own_folder
      ON storage.objects
      FOR INSERT
      TO authenticated
      WITH CHECK (
        bucket_id = 'avatars' AND
        ( position(concat(auth.uid()::text, '/') in (name)) = 1 )
      );
  END IF;
END$$;

-- Allow update/delete only within own folder
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE schemaname = 'storage' AND tablename = 'objects' AND policyname = 'avatars_user_modify_own_folder'
  ) THEN
    CREATE POLICY avatars_user_modify_own_folder
      ON storage.objects
      FOR UPDATE USING (
        bucket_id = 'avatars' AND ( position(concat(auth.uid()::text, '/') in (name)) = 1 )
      )
      TO authenticated
      WITH CHECK (
        bucket_id = 'avatars' AND ( position(concat(auth.uid()::text, '/') in (name)) = 1 )
      );
  END IF;
END$$;
