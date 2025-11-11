-- Agregar columnas categoria y condicion a la tabla productos
-- Ejecutar en SQL Editor de Supabase

-- Agregar columna categoria si no existe
ALTER TABLE productos 
ADD COLUMN IF NOT EXISTS categoria TEXT NOT NULL DEFAULT 'General';

-- Agregar columna condicion si no existe
ALTER TABLE productos 
ADD COLUMN IF NOT EXISTS condicion TEXT NOT NULL DEFAULT 'Nuevo';

-- Crear índice para búsquedas por categoría
CREATE INDEX IF NOT EXISTS idx_productos_categoria ON productos(categoria);

-- Crear índice para búsquedas por condición
CREATE INDEX IF NOT EXISTS idx_productos_condicion ON productos(condicion);

-- Opcional: Si ya existe categories_id y quieres eliminarla
-- ALTER TABLE productos DROP COLUMN IF EXISTS categories_id;
