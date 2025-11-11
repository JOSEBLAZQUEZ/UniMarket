import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  User? _user;
  bool _isLoading = false;
  String? _error;
  String? _fullName;
  String? _username;
  String? _avatarUrl;
  String? _phone;
  String? _description;
  bool _profileCompleted = false; // Nuevo campo

  AuthProvider() {
    _init();
  }

  // Getters
  User? get user => _user;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _authService.isAuthenticated();
  String? get error => _error;
  String? get fullName => _fullName;
  String? get username => _username;
  String? get avatarUrl => _avatarUrl;
  String? get phone => _phone;
  String? get description => _description;
  bool get profileCompleted => _profileCompleted; // Nuevo getter

  // Limpiar error
  void clearError() {
    _error = null;
    notifyListeners();
  }

  // Inicializar el provider
  void _init() {
    _user = _authService.currentUser;
    if (_user != null) {
      _isLoading = true;
      notifyListeners();
      _loadProfile(_user!.id);
    }
    _authService.authStateChanges.listen((AuthState state) {
      _user = state.session?.user;
      if (_user != null) {
        _isLoading = true;
        notifyListeners();
        _loadProfile(_user!.id);
      } else {
        _fullName = null;
        _username = null;
        _avatarUrl = null;
        _phone = null;
        _description = null;
        _profileCompleted = false;
        _isLoading = false;
      }
      notifyListeners();
    });
  }

  Future<void> _loadProfile(String userId) async {
    print('🔍 Cargando perfil para userId: $userId'); // Debug
    try {
      var profile = await _authService.getProfile(userId);
      print('📦 Perfil obtenido: $profile'); // Debug

      // Si no existe perfil, crear uno básico
      if (profile == null) {
        print('⚠️ Perfil no existe, creando uno nuevo...'); // Debug
        final u = _user;
        String? nombre;
        if (u != null) {
          final meta = u.userMetadata;
          if (meta != null) {
            final map = meta as Map;
            final dynamic raw = map['full_name'];
            if (raw is String) nombre = raw.trim();
          }
        }

        // Crear perfil básico
        await _authService.createProfileIfNotExists(
          userId: userId,
          nombre: nombre ?? 'Usuario',
          correo: _user?.email ?? '',
        );

        // Recargar perfil
        profile = await _authService.getProfile(userId);
        print('✨ Perfil creado: $profile'); // Debug
      }

      // Nombre completo: preferir perfiles.nombre, si no existe, usar userMetadata.full_name
      String? nameFromProfile = profile?['nombre'] as String?;
      String? nameFromMetadata;
      final u = _user; // snapshot local
      if (u != null) {
        final meta = u.userMetadata;
        if (meta != null) {
          final map = meta as Map;
          final dynamic raw = map['full_name'];
          if (raw is String) {
            final metaName = raw.trim();
            if (metaName.isNotEmpty) nameFromMetadata = metaName;
          }
        }
      }
      _fullName = (nameFromProfile != null && nameFromProfile.trim().isNotEmpty)
          ? nameFromProfile
          : nameFromMetadata;

      // Username: usar email sin @dominio
      final email = u?.email ?? '';
      _username = email.contains('@') ? email.split('@').first : email;

      // Avatar URL si existe
      _avatarUrl = profile?['foto_url'] as String?;
      _phone = profile?['telefono'] as String?;
      _description = profile?['bio'] as String?;

      // Leer el estado de profile_completed
      _profileCompleted = (profile?['profile_completed'] as bool?) ?? false;
      print('✅ Profile completed: $_profileCompleted'); // Debug
    } catch (e) {
      print('❌ Error al cargar perfil: $e'); // Debug
      // Si hay error, asumir perfil incompleto
      _profileCompleted = false;
    } finally {
      print('🏁 Finalizando carga, isLoading = false'); // Debug
      _isLoading = false; // Terminar loading siempre
      notifyListeners();
    }
  }

  // Registrar usuario
  Future<bool> signUp({
    required String email,
    required String password,
    required String fullName,
  }) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      await _authService.signUp(
        email: email,
        password: password,
        fullName: fullName,
      );

      // Consideramos registro exitoso incluso si response.user es null
      // (caso común cuando se requiere verificación por correo).
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _error =
          'Error: ${e.toString().contains('Exception:') ? e.toString().split('Exception:')[1] : e.toString()}';
      notifyListeners();
      return false;
    }
  }

  // Iniciar sesión
  Future<bool> signIn({required String email, required String password}) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final response = await _authService.signIn(
        email: email,
        password: password,
      );

      _isLoading = false;
      if (response.user != null) {
        await _loadProfile(response.user!.id);
      }
      notifyListeners();

      return response.user != null;
    } catch (e) {
      _isLoading = false;
      _error = e.toString().contains('Exception: ')
          ? e.toString().split('Exception: ')[1]
          : 'Error al iniciar sesión. Por favor, intenta de nuevo.';
      notifyListeners();
      return false;
    }
  }

  // Cerrar sesión
  Future<void> signOut() async {
    await _authService.signOut();
  }

  // Restablecer contraseña
  Future<void> resetPassword(String email) async {
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      await _authService.resetPassword(email);

      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
    }
  }

  // Actualizar perfil (users table)
  Future<bool> updateProfile({
    required String fullName,
    String? phone,
    String? avatarUrl,
    String? description,
  }) async {
    final u = _user;
    if (u == null) return false;
    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      await _authService.updateProfile(
        userId: u.id,
        fullName: fullName,
        phone: phone,
        avatarUrl: avatarUrl,
        description: description,
      );

      await _loadProfile(u.id);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
      notifyListeners();
      return false;
    }
  }

  // Eliminar cuenta completa
  Future<bool> deleteAccount() async {
    final u = _user;
    if (u == null) return false;

    try {
      _isLoading = true;
      _error = null;
      notifyListeners();

      final client = Supabase.instance.client;
      final userId = u.id;

      // 1. Obtener todas las publicaciones del usuario
      final productosResp = await client
          .from('productos')
          .select('id, imagenes_url')
          .eq('vendedor_id', userId);

      final productos = productosResp as List<dynamic>;

      // 2. Eliminar todas las imágenes de Storage
      for (var producto in productos) {
        final imagenesUrl = producto['imagenes_url'];
        if (imagenesUrl is List && imagenesUrl.isNotEmpty) {
          for (var imageUrl in imagenesUrl) {
            if (imageUrl is String && imageUrl.contains('productos/')) {
              try {
                // Extraer el path después de 'productos/'
                final startIndex = imageUrl.indexOf('productos/');
                if (startIndex != -1) {
                  final path = imageUrl.substring(
                    startIndex + 'productos/'.length,
                  );
                  await client.storage.from('productos').remove([path]);
                }
              } catch (e) {
                print('Error eliminando imagen: $e');
                // Continuar aunque falle una imagen
              }
            }
          }
        }
      }

      // 3. Eliminar todos los productos del usuario
      await client.from('productos').delete().eq('vendedor_id', userId);

      // 4. Eliminar mensajes del usuario (si existen)
      try {
        await client.from('mensajes').delete().eq('remitente_id', userId);
        await client.from('mensajes').delete().eq('destinatario_id', userId);
      } catch (e) {
        print('Error eliminando mensajes: $e');
        // Continuar aunque falle
      }

      // 5. Eliminar el perfil del usuario
      await client.from('perfiles').delete().eq('id', userId);

      // 6. Eliminar la carpeta completa del usuario en Storage
      try {
        final files = await client.storage.from('productos').list(path: userId);
        if (files.isNotEmpty) {
          final paths = files.map((f) => '$userId/${f.name}').toList();
          await client.storage.from('productos').remove(paths);
        }
      } catch (e) {
        print('Error eliminando carpeta de storage: $e');
      }

      // 7. Cerrar sesión (esto elimina la sesión local)
      await signOut();

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _isLoading = false;
      _error = 'Error al eliminar la cuenta: ${e.toString()}';
      notifyListeners();
      return false;
    }
  }
}
