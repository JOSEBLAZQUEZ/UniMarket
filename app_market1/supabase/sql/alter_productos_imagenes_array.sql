-- Ensure productos has imagenes_url TEXT[] and migrate from legacy imagen_url if present
-- Run as a database user with privileges to alter tables in schema public.

-- Add imagenes_url column if not exists
ALTER TABLE public.productos
  ADD COLUMN IF NOT EXISTS imagenes_url text[] DEFAULT '{}'::text[];

-- If old single image column exists, migrate values into the array
DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public'
      AND table_name = 'productos'
      AND column_name = 'imagen_url'
  ) THEN
    UPDATE public.productos
    SET imagenes_url = CASE
      WHEN imagenes_url IS NULL OR array_length(imagenes_url, 1) IS NULL THEN ARRAY[imagen_url]
      ELSE imagenes_url
    END
    WHERE imagen_url IS NOT NULL;

    -- Optionally drop the legacy column after verifying migration
    -- ALTER TABLE public.productos DROP COLUMN imagen_url;
  END IF;
END$$;

-- Helpful indexes
CREATE INDEX IF NOT EXISTS productos_fecha_publicacion_idx
  ON public.productos (fecha_publicacion DESC);

CREATE INDEX IF NOT EXISTS productos_vendedor_id_idx
  ON public.productos (vendedor_id);
