import 'package:supabase_flutter/supabase_flutter.dart';

class AuthService {
  final supabase = Supabase.instance.client;

  // Stream para escuchar cambios en el estado de autenticación
  Stream<AuthState> get authStateChanges => supabase.auth.onAuthStateChange;

  // Obtener usuario actual
  User? get currentUser => supabase.auth.currentUser;

  // Registrar usuario y crear fila en users
  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String fullName,
  }) async {
    try {
      final response = await supabase.auth.signUp(
        email: email,
        password: password,
        data: {'full_name': fullName},
        emailRedirectTo: 'io.supabase.unimarket://login-callback',
      );

      if (response.user != null) {
        try {
          await supabase.from('perfiles').insert({
            'id': response.user!.id,
            'nombre': fullName,
          }).execute();
        } catch (_) {
          /* no-op: puede fallar por RLS o duplicado si ya existe */
        }
      }

      return response;
    } catch (e) {
      final message = e.toString().toLowerCase();
      if (message.contains('already registered') ||
          message.contains('unique constraint')) {
        throw Exception(
          'Ya existe una cuenta con este correo electrónico. Por favor, inicia sesión.',
        );
      } else if (message.contains('password')) {
        throw Exception('La contraseña debe tener al menos 6 caracteres.');
      } else if (message.contains('invalid email')) {
        throw Exception('El correo electrónico ingresado no es válido.');
      } else {
        throw Exception(
          'Error durante el registro: Por favor, verifica tus datos e intenta de nuevo.',
        );
      }
    }
  }

  // Iniciar sesión con email y contraseña
  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final response = await supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );
      if (response.user == null) {
        throw Exception(
          'No se pudo iniciar sesión. Por favor, verifica tus credenciales.',
        );
      }
      return response;
    } catch (e) {
      final message = e.toString().toLowerCase();
      if (message.contains('invalid login credentials')) {
        throw Exception(
          'No encontramos una cuenta con estas credenciales. ¿Ya te has registrado?',
        );
      } else if (message.contains('email not confirmed')) {
        throw Exception(
          'Por favor, confirma tu correo electrónico antes de iniciar sesión.',
        );
      } else if (message.contains('invalid email')) {
        throw Exception('El correo electrónico ingresado no es válido.');
      } else {
        throw Exception(
          'Error al iniciar sesión. Por favor, intenta de nuevo.',
        );
      }
    }
  }

  // Cerrar sesión
  Future<void> signOut() async {
    try {
      await supabase.auth.signOut();
    } catch (e) {
      // log opcional
    }
  }

  // Verificar si el usuario está autenticado
  bool isAuthenticated() => currentUser != null;

  // Restablecer contraseña
  Future<void> resetPassword(String email) async {
    await supabase.auth.resetPasswordForEmail(
      email,
      redirectTo: 'io.supabase.unimarket://reset-password',
    );
  }

  // Obtener perfil del usuario desde la tabla perfiles
  Future<Map<String, dynamic>?> getProfile(String userId) async {
    try {
      final response = await supabase
          .from('perfiles')
          .select()
          .eq('id', userId)
          .maybeSingle();
      if (response == null) return null;
      return Map<String, dynamic>.from(response as Map);
    } catch (e) {
      print('Error al obtener perfil: $e'); // Debug
      return null;
    }
  }

  // Crear perfil si no existe (para usuarios antiguos)
  Future<void> createProfileIfNotExists({
    required String userId,
    required String nombre,
    required String correo,
  }) async {
    try {
      await supabase.from('perfiles').insert({
        'id': userId,
        'nombre': nombre,
        'correo': correo,
        'profile_completed': false,
      });
    } catch (e) {
      print('Error al crear perfil: $e'); // Debug
      // Puede fallar si ya existe, está bien
    }
  }

  // Actualizar perfil del usuario en perfiles
  Future<void> updateProfile({
    required String userId,
    required String fullName,
    String? phone,
    String? avatarUrl,
    String? description,
  }) async {
    // Construir objeto solo con campos que se pueden actualizar
    // NO incluimos correo por seguridad (no debe cambiar)
    final data = <String, dynamic>{
      'nombre': fullName,
      'profile_completed': true, // Marca como completado cuando se actualiza
      if (phone != null) 'telefono': phone,
      if (avatarUrl != null) 'foto_url': avatarUrl,
      if (description != null) 'bio': description,
    };

    try {
      // UPDATE (no upsert) porque el perfil ya debe existir
      await supabase.from('perfiles').update(data).eq('id', userId).execute();

      // Verificar que el cambio se refleje
      final verify = await supabase
          .from('perfiles')
          .select()
          .eq('id', userId)
          .maybeSingle()
          .execute();

      final map = (verify.data is Map)
          ? Map<String, dynamic>.from(verify.data as Map)
          : null;
      if (map == null ||
          (map['nombre'] as String?) == null ||
          (map['nombre'] as String).trim().isEmpty) {
        throw Exception('No se pudo confirmar la actualización del perfil.');
      }
    } catch (e) {
      final msg = e.toString().toLowerCase();
      if (msg.contains('relation') &&
          msg.contains('perfiles') &&
          msg.contains('does not exist')) {
        throw Exception(
          'La tabla public.perfiles no existe en tu base de datos.',
        );
      }
      if (msg.contains('row-level security') ||
          msg.contains('permission denied')) {
        throw Exception(
          'Permisos insuficientes por RLS. Asegúrate de haber habilitado las políticas para public.perfiles.',
        );
      }
      if (msg.contains('duplicate key value') && msg.contains('username')) {
        throw Exception('El nombre de usuario ya está en uso. Elige otro.');
      }
      throw Exception('No se pudo actualizar el perfil: $e');
    }
  }
}
