-- Storage bucket and policies for product images in bucket "productos"
-- NOTE: These commands must be executed as the database owner (role: postgres)
-- because they alter storage policies on storage.objects.

-- Create bucket 'productos' if it doesn't exist (public read enabled)
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM storage.buckets WHERE name = 'productos'
  ) THEN
    PERFORM storage.create_bucket('productos', public => true);
  END IF;
END$$;

-- Enable RLS on storage.objects (usually already enabled by Supabase)
-- Requires owner role; safe if already enabled
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policy WHERE polname = 'rls_placeholder_objects_check'
  ) THEN
    -- No-op placeholder to avoid failing if RLS is already enabled
    -- If you see an error here, comment this DO block out; RLS is typically enabled by default.
    PERFORM 1;
  END IF;
END$$;

ALTER TABLE storage.objects ENABLE ROW LEVEL SECURITY;

-- Drop and recreate policies for bucket 'productos'
DROP POLICY IF EXISTS "Public read for productos" ON storage.objects;
CREATE POLICY "Public read for productos"
  ON storage.objects
  FOR SELECT
  USING (bucket_id = 'productos');

DROP POLICY IF EXISTS "Authenticated users can upload to own folder in productos" ON storage.objects;
CREATE POLICY "Authenticated users can upload to own folder in productos"
  ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id = 'productos'
    AND split_part(name, '/', 1) = auth.uid()::text
  );

DROP POLICY IF EXISTS "Authenticated users update own objects in productos" ON storage.objects;
CREATE POLICY "Authenticated users update own objects in productos"
  ON storage.objects
  FOR UPDATE TO authenticated
  USING (
    bucket_id = 'productos'
    AND split_part(name, '/', 1) = auth.uid()::text
  )
  WITH CHECK (
    bucket_id = 'productos'
    AND split_part(name, '/', 1) = auth.uid()::text
  );

DROP POLICY IF EXISTS "Authenticated users delete own objects in productos" ON storage.objects;
CREATE POLICY "Authenticated users delete own objects in productos"
  ON storage.objects
  FOR DELETE TO authenticated
  USING (
    bucket_id = 'productos'
    AND split_part(name, '/', 1) = auth.uid()::text
  );

-- Usage convention:
-- Uploads must use object names beginning with the user's UID, e.g.
--   <uid>/some-folder/filename.jpg
-- ProductsService already uploads to uid/...
