-- Agregar columna vendido a la tabla productos
-- Ejecutar en SQL Editor de Supabase

ALTER TABLE productos 
ADD COLUMN IF NOT EXISTS vendido BOOLEAN NOT NULL DEFAULT false;

-- Crear índice para búsquedas de productos no vendidos
CREATE INDEX IF NOT EXISTS idx_productos_vendido ON productos(vendido);

-- Comentario: Los productos con vendido=true no aparecerán en búsquedas públicas
-- pero seguirán visibles en "Mis productos" del vendedor
