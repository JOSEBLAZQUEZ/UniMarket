import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../providers/theme_provider.dart';
import '../../providers/auth_provider.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _openRoute(BuildContext context, String route) async {
    try {
      await Navigator.of(context).pushNamed(route);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ruta no disponible aún: $route'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _sendFeedback() async {
    final uri = Uri.parse('mailto:unimarket.soporte@gmail.com');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  void _showDeleteAccountDialog(BuildContext context) {
    final authProvider = context.read<AuthProvider>();

    showDialog(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning, color: Colors.red),
            SizedBox(width: 8),
            Text('¿Eliminar cuenta?'),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Esta acción es permanente y no se puede deshacer.',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 12),
            Text('Se eliminarán:'),
            SizedBox(height: 8),
            Text('• Todas tus publicaciones'),
            Text('• Todas las imágenes de tus productos'),
            Text('• Tu perfil completo'),
            Text('• Tu cuenta de usuario'),
            SizedBox(height: 12),
            Text(
              '¿Estás seguro de que deseas continuar?',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(dialogContext).pop();
              await _deleteAccount(context, authProvider);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Eliminar cuenta'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteAccount(
    BuildContext context,
    AuthProvider authProvider,
  ) async {
    // Mostrar diálogo de progreso
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) => WillPopScope(
        onWillPop: () async => false,
        child: const AlertDialog(
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Eliminando cuenta...'),
              SizedBox(height: 8),
              Text(
                'Esto puede tomar unos momentos',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );

    try {
      final success = await authProvider.deleteAccount();

      if (!context.mounted) return;

      // Cerrar diálogo de progreso
      Navigator.of(context).pop();

      if (success) {
        // Mostrar mensaje de éxito
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Tu cuenta ha sido eliminada exitosamente'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 3),
          ),
        );

        // Navegar a login (limpiando stack)
        Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
      } else {
        // Mostrar error
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(authProvider.error ?? 'Error al eliminar la cuenta'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (!context.mounted) return;

      // Cerrar diálogo de progreso
      Navigator.of(context).pop();

      // Mostrar error
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error inesperado: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  void _showAbout(BuildContext context) {
    showAboutDialog(
      context: context,
      applicationName: 'UniMarket',
      applicationVersion: '1.0.0 Beta',
      applicationLegalese: 'Proyecto académico / versión beta.',
      children: const [
        Padding(
          padding: EdgeInsets.only(top: 12.0),
          child: Text(
            'UniMarket es un marketplace universitario para comprar y vender artículos entre estudiantes. Esta es una versión beta enfocada en probar el flujo principal.',
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Configuración')),
      body: ListView(
        padding: const EdgeInsets.symmetric(vertical: 8),
        children: [
          // Cuenta
          _SectionHeader(title: 'Cuenta'),
          ListTile(
            leading: const Icon(Icons.person),
            title: const Text('Editar perfil'),
            onTap: () => _openRoute(context, '/editProfile'),
          ),
          ListTile(
            leading: const Icon(Icons.lock),
            title: const Text('Cambiar contraseña'),
            onTap: () => _openRoute(context, '/changePassword'),
          ),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Cerrar sesión'),
            onTap: () async {
              // TODO: reemplazar por un servicio centralizado si se agrega un Flow de confirmación
              await context.read<AuthProvider>().signOut();
              if (context.mounted) {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(const SnackBar(content: Text('Sesión cerrada')));
                Navigator.of(context).pop();
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete_forever, color: Colors.red),
            title: const Text(
              'Eliminar cuenta',
              style: TextStyle(color: Colors.red),
            ),
            subtitle: const Text('Elimina tu cuenta y todas tus publicaciones'),
            onTap: () => _showDeleteAccountDialog(context),
          ),

          const Divider(height: 24),

          // Preferencias
          _SectionHeader(title: 'Preferencias'),
          SwitchListTile(
            secondary: const Icon(Icons.dark_mode),
            title: const Text('Tema oscuro'),
            value: themeProvider.isDarkMode,
            onChanged: (v) => themeProvider.setDarkMode(v),
          ),

          const Divider(height: 24),

          // Soporte
          _SectionHeader(title: 'Soporte'),
          ListTile(
            leading: const Icon(Icons.help),
            title: const Text('Centro de ayuda'),
            onTap: () => _openRoute(context, '/help'),
          ),
          ListTile(
            leading: const Icon(Icons.mail),
            title: const Text('Enviar comentarios'),
            onTap: _sendFeedback,
          ),

          const Divider(height: 24),

          // Información
          _SectionHeader(title: 'Información'),
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('Versión de la app'),
            subtitle: Text('Versión 1.0.0 Beta'),
          ),
          ListTile(
            leading: const Icon(Icons.info),
            title: const Text('Acerca de UniMarket'),
            onTap: () => _showAbout(context),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(
      context,
    ).textTheme.bodySmall?.color?.withOpacity(0.7);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(
        title.toUpperCase(),
        style: TextStyle(fontSize: 12, color: color, letterSpacing: 1.1),
      ),
    );
  }
}
