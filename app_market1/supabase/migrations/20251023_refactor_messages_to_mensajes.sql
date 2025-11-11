-- Refactor tabla messages -> mensajes con nuevas columnas y nombres

-- Renombrar tabla si existe y la nueva no existe aún
DO $$ BEGIN
  IF to_regclass('public.mensajes') IS NULL AND to_regclass('public.messages') IS NOT NULL THEN
    ALTER TABLE public.messages RENAME TO mensajes;
  END IF;
END $$;

-- Renombrar columnas si existen con nombres antiguos
DO $$ BEGIN
  IF to_regclass('public.mensajes') IS NOT NULL THEN
    -- sender_id -> remitente_id
    IF EXISTS (
      SELECT 1 FROM information_schema.columns
      WHERE table_schema = 'public' AND table_name = 'mensajes' AND column_name = 'sender_id'
    ) THEN
      ALTER TABLE public.mensajes RENAME COLUMN sender_id TO remitente_id;
    END IF;

    -- content -> contenido
    IF EXISTS (
      SELECT 1 FROM information_schema.columns
      WHERE table_schema = 'public' AND table_name = 'mensajes' AND column_name = 'content'
    ) THEN
      ALTER TABLE public.mensajes RENAME COLUMN content TO contenido;
    END IF;

    -- created_at -> fecha_creacion
    IF EXISTS (
      SELECT 1 FROM information_schema.columns
      WHERE table_schema = 'public' AND table_name = 'mensajes' AND column_name = 'created_at'
    ) THEN
      ALTER TABLE public.mensajes RENAME COLUMN created_at TO fecha_creacion;
    END IF;
  END IF;
END $$;

-- Agregar columnas nuevas si faltan
DO $$ BEGIN
  IF to_regclass('public.mensajes') IS NOT NULL THEN
    -- destinatario_id
    IF NOT EXISTS (
      SELECT 1 FROM information_schema.columns
      WHERE table_schema = 'public' AND table_name = 'mensajes' AND column_name = 'destinatario_id'
    ) THEN
      ALTER TABLE public.mensajes ADD COLUMN destinatario_id uuid REFERENCES auth.users;
    END IF;

    -- producto_id
    IF NOT EXISTS (
      SELECT 1 FROM information_schema.columns
      WHERE table_schema = 'public' AND table_name = 'mensajes' AND column_name = 'producto_id'
    ) THEN
      ALTER TABLE public.mensajes ADD COLUMN producto_id uuid REFERENCES products;
    END IF;
  END IF;
END $$;

-- Backfill destinatario_id en base a la tabla chats
DO $$ BEGIN
  IF to_regclass('public.mensajes') IS NOT NULL THEN
    UPDATE public.mensajes m
    SET destinatario_id = CASE
      WHEN c.buyer_id = m.remitente_id THEN c.seller_id
      WHEN c.seller_id = m.remitente_id THEN c.buyer_id
      ELSE destinatario_id
    END
    FROM public.chats c
    WHERE m.chat_id = c.id AND m.destinatario_id IS NULL;

    -- Enforzar NOT NULL si ya está poblado
    IF EXISTS (SELECT 1 FROM public.mensajes WHERE destinatario_id IS NULL) THEN
      -- hay registros vacíos; dejar como NULL por ahora
      RAISE NOTICE 'Existen mensajes sin destinatario_id; completar manualmente antes de aplicar NOT NULL';
    ELSE
      ALTER TABLE public.mensajes ALTER COLUMN destinatario_id SET NOT NULL;
    END IF;
  END IF;
END $$;

-- Habilitar RLS y políticas en la tabla mensajes
DO $$ BEGIN
  IF to_regclass('public.mensajes') IS NOT NULL THEN
    -- Habilitar RLS
    EXECUTE 'ALTER TABLE public.mensajes ENABLE ROW LEVEL SECURITY';

    -- Eliminar políticas antiguas sobre messages si existían
    IF to_regclass('public.messages') IS NOT NULL THEN
      -- noop: la tabla antigua aún existe, no tocar. Si fue renombrada, las políticas se movieron.
    END IF;

    -- Borrar políticas existentes con nombres antiguos si existen
    PERFORM 1 FROM pg_policies WHERE schemaname='public' AND tablename='mensajes' AND policyname = 'Participantes pueden ver mensajes del chat';
    IF FOUND THEN
      EXECUTE 'DROP POLICY "Participantes pueden ver mensajes del chat" ON public.mensajes';
    END IF;
    PERFORM 1 FROM pg_policies WHERE schemaname='public' AND tablename='mensajes' AND policyname = 'Participantes pueden enviar mensajes';
    IF FOUND THEN
      EXECUTE 'DROP POLICY "Participantes pueden enviar mensajes" ON public.mensajes';
    END IF;

    -- Crear políticas
    EXECUTE $$
      CREATE POLICY "Participantes pueden ver mensajes del chat"
      ON public.mensajes FOR SELECT TO authenticated
      USING (
        auth.uid() IN (
          SELECT buyer_id FROM public.chats WHERE id = mensajes.chat_id
          UNION
          SELECT seller_id FROM public.chats WHERE id = mensajes.chat_id
        )
      )
    $$;

    EXECUTE $$
      CREATE POLICY "Participantes pueden enviar mensajes"
      ON public.mensajes FOR INSERT TO authenticated
      WITH CHECK (
        auth.uid() IN (
          SELECT buyer_id FROM public.chats WHERE id = chat_id
          UNION
          SELECT seller_id FROM public.chats WHERE id = chat_id
        )
      )
    $$;
  END IF;
END $$;

-- Índices útiles
DO $$ BEGIN
  IF to_regclass('public.mensajes') IS NOT NULL THEN
    CREATE INDEX IF NOT EXISTS idx_mensajes_chat_id ON public.mensajes(chat_id);
    CREATE INDEX IF NOT EXISTS idx_mensajes_fecha_creacion ON public.mensajes(fecha_creacion);
  END IF;
END $$;

-- Recargar caché de PostgREST/Supabase
NOTIFY pgrst, 'reload schema';
