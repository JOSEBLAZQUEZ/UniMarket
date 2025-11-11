# 🔧 Instrucciones: Aplicar Migración profile_completed

## 📌 Problema Resuelto
**Antes:** Cada vez que inicias sesión, se mostraba la pantalla de editar perfil.  
**Ahora:** La pantalla de editar perfil solo aparece cuando creas una cuenta nueva.

---

## 🗄️ Migración de Base de Datos

### Paso 1: Ir a Supabase Dashboard
1. Abre [https://supabase.com/dashboard](https://supabase.com/dashboard)
2. Selecciona tu proyecto
3. Ve a **SQL Editor** (en el menú lateral izquierdo)

### Paso 2: Ejecutar la Migración
1. Copia el siguiente código SQL:

```sql
-- Add profile_completed column to users table
-- This tracks if the user has completed their profile setup after registration

alter table public.users 
add column if not exists profile_completed boolean default false;

-- For existing users with full_name, mark as completed
update public.users 
set profile_completed = true 
where full_name is not null and full_name != '';
```

2. Pégalo en el **SQL Editor**
3. Haz clic en **Run** (o presiona Ctrl+Enter / Cmd+Enter)
4. Deberías ver: `Success. No rows returned`

---

## ✅ Verificación

Para verificar que la columna se agregó correctamente, ejecuta esta consulta:

```sql
select id, email, full_name, profile_completed 
from public.users 
limit 5;
```

Deberías ver una nueva columna `profile_completed` con valores `true` o `false`.

---

## 🔄 Flujo Actualizado

### **Caso 1: Registro de nueva cuenta**
1. Usuario se registra con email/contraseña/nombre
2. Se crea registro en `auth.users` y `public.users`
3. `profile_completed = false` (por defecto)
4. App lo redirige a **EditProfileScreen** para completar perfil
5. Al guardar perfil → `profile_completed = true`
6. Próximos inicios de sesión → va directo a **HomeScreen**

### **Caso 2: Inicio de sesión de cuenta existente**
1. Usuario inicia sesión
2. App verifica `profile_completed` en BD
3. Si `true` → va directo a **HomeScreen** ✅
4. Si `false` → va a **EditProfileScreen** (primera vez)

---

## 📁 Archivos Modificados

### **1. `lib/main.dart`**
```dart
// ANTES: Verificaba si el nombre estaba completo
final isProfileComplete = name != null && name.isNotEmpty;

// AHORA: Usa el campo profile_completed de BD
return authProvider.profileCompleted
    ? const HomeScreen()
    : const EditProfileScreen();
```

### **2. `lib/providers/auth_provider.dart`**
```dart
// Agregado:
bool _profileCompleted = false;
bool get profileCompleted => _profileCompleted;

// En _loadProfile():
_profileCompleted = (profile?['profile_completed'] as bool?) ?? false;
```

### **3. `lib/services/auth_service.dart`**
```dart
// En updateProfile():
final data = <String, dynamic>{
  'id': userId,
  'full_name': fullName,
  'profile_completed': true, // ← Marca como completado al actualizar
  // ... otros campos
};
```

### **4. `supabase/migrations/20251105_add_profile_completed.sql`**
Archivo SQL nuevo con la migración.

---

## 🧪 Cómo Probar

### **Prueba 1: Cuenta Existente (ya registrada)**
1. Cierra sesión en la app
2. Inicia sesión con tu cuenta
3. **Resultado esperado:** Vas directo a HomeScreen (sin pasar por EditProfileScreen) ✅

### **Prueba 2: Cuenta Nueva (registro)**
1. Registra una nueva cuenta
2. Verifica tu email y confirma
3. Inicia sesión
4. **Resultado esperado:** Te lleva a EditProfileScreen para completar perfil
5. Completa el perfil y guarda
6. **Resultado esperado:** Vas a HomeScreen
7. Cierra sesión e inicia nuevamente
8. **Resultado esperado:** Ahora vas directo a HomeScreen ✅

---

## 🐛 Troubleshooting

### **Problema: Sigo viendo EditProfileScreen en cada inicio de sesión**
**Solución:**
1. Verifica que ejecutaste la migración SQL en Supabase
2. Verifica que tu usuario tiene `profile_completed = true`:
   ```sql
   select profile_completed from public.users where email = 'tu@email.com';
   ```
3. Si es `false`, actualízalo manualmente:
   ```sql
   update public.users set profile_completed = true where email = 'tu@email.com';
   ```

### **Problema: Error "column profile_completed does not exist"**
**Solución:**
1. La migración no se ejecutó correctamente
2. Ve a Supabase Dashboard → SQL Editor
3. Ejecuta de nuevo el script de migración
4. Reinicia la app con hot restart (Shift+R en Flutter)

---

## 📊 Diagrama de Flujo

```
┌─────────────────┐
│  App Inicia     │
└────────┬────────┘
         │
         ▼
┌─────────────────┐
│ ¿Autenticado?   │
└────┬───────┬────┘
     │       │
   NO│       │YES
     │       │
     ▼       ▼
┌──────┐  ┌──────────────────────┐
│Login │  │ ¿profile_completed?  │
└──────┘  └───────┬──────────┬───┘
                  │          │
                YES│         │NO
                  │          │
                  ▼          ▼
            ┌──────────┐  ┌─────────────────┐
            │HomeScreen│  │EditProfileScreen│
            └──────────┘  └────────┬────────┘
                                   │
                          [Guardar Perfil]
                                   │
                                   ▼
                          profile_completed = true
                                   │
                                   ▼
                             ┌──────────┐
                             │HomeScreen│
                             └──────────┘
```

---

## 🎯 Beneficios

✅ **Mejor UX:** No obligas a usuarios existentes a completar perfil en cada login  
✅ **Coherencia:** Nuevos usuarios SÍ completan perfil al inicio  
✅ **Escalabilidad:** Campo booleano simple y eficiente  
✅ **Manteniblidad:** Lógica clara y separada en BD

---

**Fecha de implementación:** 5 de noviembre de 2025  
**Versión:** 3.0  
**Estado:** ✅ Listo para aplicar migración
