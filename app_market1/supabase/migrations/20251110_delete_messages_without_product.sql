-- Eliminar mensajes que no tienen producto_id asociado
-- Esto limpia los mensajes de prueba y chats antiguos sin producto

DELETE FROM mensajes
WHERE producto_id IS NULL;

-- Hacer que producto_id sea NOT NULL para futuros mensajes (opcional)
-- Descomentar la siguiente línea si quieres forzar que todos los mensajes tengan producto
-- ALTER TABLE mensajes ALTER COLUMN producto_id SET NOT NULL;
