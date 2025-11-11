-- ============================================================
-- SCRIPT COMPLETO: Crear tabla users y agregar profile_completed
-- EJECUTA ESTE SCRIPT EN SUPABASE SQL EDITOR
-- ============================================================

-- PASO 1: Crear tabla public.users
-- ============================================================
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

-- PASO 2: Crear función para actualizar updated_at
-- ============================================================
create or replace function public.set_updated_at()
returns trigger as $$
begin
  new.updated_at = timezone('utc'::text, now());
  return new;
end;
$$ language plpgsql;

-- PASO 3: Crear trigger para updated_at
-- ============================================================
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

-- PASO 4: Habilitar Row Level Security
-- ============================================================
alter table public.users enable row level security;

-- PASO 5: Crear políticas de seguridad (RLS Policies)
-- ============================================================

-- Policy: Insertar su propio perfil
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

-- Policy: Actualizar su propio perfil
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

-- Policy: Ver su propio perfil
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

-- PASO 6: Agregar columna profile_completed
-- ============================================================
alter table public.users 
add column if not exists profile_completed boolean default false;

-- PASO 7: Marcar usuarios existentes con nombre completo como completados
-- ============================================================
update public.users 
set profile_completed = true 
where full_name is not null and full_name != '';

-- PASO 8: Crear índices para mejorar rendimiento (opcional)
-- ============================================================
create index if not exists users_email_idx on public.users(email);
create index if not exists users_username_idx on public.users(username);

-- ============================================================
-- SCRIPT COMPLETADO
-- Ahora reinicia tu app Flutter y debería funcionar correctamente
-- ============================================================

-- VERIFICACIÓN: Ejecuta esta consulta para ver la tabla creada
-- SELECT column_name, data_type, is_nullable 
-- FROM information_schema.columns 
-- WHERE table_schema = 'public' AND table_name = 'users';
