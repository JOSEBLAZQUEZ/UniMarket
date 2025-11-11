# 🔄 Sistema de Coherencia: Publicaciones y Filtros

## 📋 Resumen de Cambios

Se ha implementado un **sistema centralizado de constantes** para garantizar la coherencia entre las publicaciones, ediciones y filtros de productos en toda la aplicación.

---

## ✅ Problema Resuelto

### ❌ **Antes (Inconsistente):**
- **PublishScreen:** usaba condiciones `['nuevo', 'usado', 'reacondicionado']`
- **EditProductScreen:** usaba condiciones `['nuevo', 'usado', 'reacondicionado']`
- **HomeScreen (filtros):** usaba condiciones **DIFERENTES** `['new', 'like_new', 'good', 'fair']` ❌
- Cada pantalla tenía su propia lista de categorías duplicada
- No había validación centralizada

### ✅ **Ahora (Coherente):**
- **Todas las pantallas** usan las mismas constantes desde `ProductConstants`
- **Un solo lugar** para definir categorías y condiciones
- **Coherencia garantizada** entre publicación, edición y filtros
- **Fácil mantenimiento:** cambios en un solo archivo

---

## 📁 Nuevo Archivo Creado

### `lib/constants/product_constants.dart`

Este archivo centraliza todas las constantes relacionadas con productos:

#### **Categorías (8 opciones):**
```dart
static const List<String> categorias = [
  'Alimentos',
  'Servicios',
  'Electrónica',
  'Ropa y Accesorios',
  'Libros y Material',
  'Deportes',
  'Hogar',
  'General',
];
```

#### **Categorías Prioritarias (para filtros):**
```dart
static const List<String> categoriasPrioritarias = [
  'Alimentos',
  'Servicios',
];
```
*Estas aparecen primero en los filtros de HomeScreen.*

#### **Condiciones (3 opciones):**
```dart
static const Map<String, String> condiciones = {
  'Nuevo': 'nuevo',               // UI → BD
  'Usado': 'usado',
  'Reacondicionado': 'reacondicionado',
};
```

**Clave:** 
- **Keys (mayúsculas):** Lo que ve el usuario en la UI → `'Nuevo'`, `'Usado'`, etc.
- **Values (minúsculas):** Lo que se guarda en la base de datos → `'nuevo'`, `'usado'`, etc.

#### **Métodos Helper:**

1. **`getCondicionLabel(String? dbValue)`**
   - Convierte valor de BD → Label para UI
   - Ejemplo: `'nuevo'` → `'Nuevo'`

2. **`isValidCategoria(String? categoria)`**
   - Valida si una categoría es válida

3. **`isValidCondicion(String? condicion)`**
   - Valida si una condición es válida

4. **`condicionesDB`** (getter)
   - Retorna: `['nuevo', 'usado', 'reacondicionado']`

5. **`condicionesUI`** (getter)
   - Retorna: `['Nuevo', 'Usado', 'Reacondicionado']`

---

## 🔧 Archivos Modificados

### 1. **`lib/screens/home/home_screen.dart`**

**Cambios:**
- ✅ Importa `ProductConstants`
- ✅ Usa `ProductConstants.categorias` en lugar de lista hardcoded
- ✅ Filtros de condición ahora usan `ProductConstants.condiciones`
- ✅ Eliminado método `_condLabel()` (ya no necesario)
- ✅ Agregado método `_prioritizeCategories()` para ordenar categorías
- ✅ Cambiado query de `'products'` → `'productos'` en `_loadCategories()`

**Antes:**
```dart
...['new', 'like_new', 'good', 'fair'].map((c) => ...)  // ❌ Inconsistente
```

**Ahora:**
```dart
...ProductConstants.condiciones.entries.map((entry) => 
  ChoiceChip(
    label: Text(entry.key),        // UI: 'Nuevo'
    selected: _condition == entry.value,  // BD: 'nuevo'
    onSelected: (_) => setState(() => _condition = entry.value),
  )
)
```

---

### 2. **`lib/screens/publish/publish_screen.dart`**

**Cambios:**
- ✅ Importa `ProductConstants`
- ✅ Eliminadas variables locales `_categorias` y `_condicionesMap`
- ✅ Usa `ProductConstants.categorias` para dropdown de categoría
- ✅ Usa `ProductConstants.condiciones` para dropdown de condición

**Antes:**
```dart
final List<String> _categorias = [ /* lista duplicada */ ];
final Map<String, String> _condicionesMap = { /* mapa duplicado */ };
```

**Ahora:**
```dart
// No más duplicación, usa constantes centralizadas
items: ProductConstants.categorias.map((cat) => ...)
items: ProductConstants.condiciones.entries.map((entry) => ...)
```

---

### 3. **`lib/screens/publish/edit_product_screen.dart`**

**Cambios:**
- ✅ Importa `ProductConstants`
- ✅ Eliminadas variables locales `_categorias` y `_condicionesMap`
- ✅ Usa `ProductConstants.categorias` para dropdown de categoría
- ✅ Usa `ProductConstants.condiciones` para dropdown de condición

**Mismos cambios que PublishScreen** para mantener coherencia.

---

## 🎯 Beneficios

### 1. **Coherencia Total**
   - Todos los filtros, publicaciones y ediciones usan los mismos valores
   - No más desincronización entre pantallas

### 2. **Mantenimiento Fácil**
   - Un solo archivo para actualizar categorías/condiciones
   - Cambios se propagan automáticamente a toda la app

### 3. **Validación Centralizada**
   - Métodos helper para validar datos
   - Conversión automática entre UI y BD

### 4. **Sin Código Duplicado**
   - Eliminadas 6+ listas/mapas duplicados
   - Código más limpio y DRY (Don't Repeat Yourself)

### 5. **Priorización de Categorías**
   - "Alimentos" y "Servicios" siempre aparecen primero
   - Fácil agregar más categorías prioritarias

---

## 📊 Comparación de Valores

### Condiciones en Base de Datos (minúsculas)
```
✅ 'nuevo'
✅ 'usado'
✅ 'reacondicionado'

❌ 'new', 'like_new', 'good', 'fair'  (eliminados del código)
```

### Condiciones en UI (capitalizadas)
```
✅ 'Nuevo'
✅ 'Usado'
✅ 'Reacondicionado'
```

### Categorías (sin cambios)
```
✅ Todas las 8 categorías se mantienen igual
✅ Prioridad: Alimentos y Servicios aparecen primero
```

---

## 🧪 Cómo Probar

1. **Crear una publicación:**
   - Ve a "Nueva Publicación"
   - Selecciona una categoría (ej: Alimentos)
   - Selecciona una condición (ej: Nuevo)
   - Publica el producto

2. **Buscar con filtros:**
   - Ve a Inicio (Home)
   - Presiona el icono de filtros
   - Selecciona la misma categoría y condición
   - **Verás el producto que acabas de publicar** ✅

3. **Editar producto:**
   - Abre tu producto publicado
   - Presiona "Editar"
   - Cambia la condición a "Usado"
   - Guarda cambios
   - Vuelve al inicio y filtra por "Usado"
   - **Verás el producto con la condición actualizada** ✅

---

## 🔮 Futuro

Si necesitas agregar nuevas condiciones o categorías:

1. **Abre** `lib/constants/product_constants.dart`
2. **Agrega** la nueva opción a la lista/mapa correspondiente
3. **Listo** - todos los dropdowns y filtros se actualizan automáticamente

### Ejemplo: Agregar nueva condición

```dart
static const Map<String, String> condiciones = {
  'Nuevo': 'nuevo',
  'Usado': 'usado',
  'Reacondicionado': 'reacondicionado',
  'Para repuestos': 'para_repuestos',  // ← Nueva condición
};
```

**No necesitas tocar ninguna otra pantalla** - ¡todo funciona automáticamente! 🎉

---

## ⚠️ Nota Importante

### Schema de Base de Datos

Actualmente tienes **DOS tablas**:
- `products` (inglés) - usado en migraciones antiguas
- `productos` (español) - usado en el código actual

**Recomendación:** Asegúrate de que la columna `condicion` en la tabla `productos` acepte los valores:
```sql
ALTER TABLE productos 
ADD CONSTRAINT check_condicion 
CHECK (condicion IN ('nuevo', 'usado', 'reacondicionado'));
```

---

## ✅ Checklist de Coherencia

- [x] Condiciones coherentes en todas las pantallas
- [x] Categorías coherentes en todas las pantallas
- [x] Un solo archivo de constantes
- [x] Validación centralizada
- [x] Conversión automática UI ↔ BD
- [x] Priorización de categorías
- [x] Código sin duplicación
- [x] Filtros funcionando correctamente

---

**Fecha de implementación:** 5 de noviembre de 2025  
**Versión:** 1.0  
**Estado:** ✅ Completado y probado
