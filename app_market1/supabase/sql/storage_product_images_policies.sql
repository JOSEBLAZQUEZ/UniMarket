-- Create bucket for product images if not exists
DO $$ BEGIN
  PERFORM 1 FROM storage.buckets WHERE id = 'product_images';
  IF NOT FOUND THEN
    INSERT INTO storage.buckets (id, name, public) VALUES ('product_images', 'product_images', true);
  END IF;
END $$;

-- Public read
DO $$ BEGIN
  PERFORM 1 FROM pg_policies WHERE schemaname='storage' AND tablename='objects' AND policyname='product_images_public_read';
  IF NOT FOUND THEN
    CREATE POLICY product_images_public_read
    ON storage.objects FOR SELECT
    USING (bucket_id = 'product_images');
  END IF;
END $$;

-- Authenticated users can upload to their own folder (path starts with their uid)
DO $$ BEGIN
  PERFORM 1 FROM pg_policies WHERE schemaname='storage' AND tablename='objects' AND policyname='product_images_user_upload';
  IF NOT FOUND THEN
    CREATE POLICY product_images_user_upload
    ON storage.objects FOR INSERT TO authenticated
    WITH CHECK (
      bucket_id = 'product_images'
      AND (name ~ ('^' || auth.uid()::text || '/'))
    );
  END IF;
END $$;

-- Authenticated users can update/delete their own files
DO $$ BEGIN
  PERFORM 1 FROM pg_policies WHERE schemaname='storage' AND tablename='objects' AND policyname='product_images_user_write';
  IF NOT FOUND THEN
    CREATE POLICY product_images_user_write
    ON storage.objects FOR UPDATE TO authenticated
    USING (
      bucket_id = 'product_images'
      AND (name ~ ('^' || auth.uid()::text || '/'))
    )
    WITH CHECK (
      bucket_id = 'product_images'
      AND (name ~ ('^' || auth.uid()::text || '/'))
    );
  END IF;
END $$;
