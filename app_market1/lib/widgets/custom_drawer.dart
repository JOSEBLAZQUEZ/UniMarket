import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../screens/publish/publish_screen.dart';
import '../screens/chat/chat_list_screen.dart';
import '../providers/auth_provider.dart';
import '../screens/publish/my_listings_screen.dart';
import '../screens/home/home_screen.dart';
import '../providers/chat_provider.dart';
import '../screens/settings/settings_screen.dart';

enum DrawerSection { home, myListings, publish, chats, settings }

class CustomDrawer extends StatelessWidget {
  final DrawerSection current;
  const CustomDrawer({super.key, required this.current});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          // Header del drawer
          Consumer<AuthProvider>(
            builder: (context, auth, _) {
              final email = auth.user?.email ?? '';
              final name = auth.fullName?.trim();
              final displayName = (name != null && name.isNotEmpty)
                  ? name
                  : (email.isNotEmpty ? email.split('@').first : 'Usuario');

              return InkWell(
                onTap: () {
                  Navigator.pop(context);
                  Navigator.of(context).pushNamed('/profile');
                },
                child: DrawerHeader(
                  decoration: BoxDecoration(
                    color: Theme.of(context).primaryColor,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: Colors.white,
                        child: Text(
                          displayName.isNotEmpty
                              ? displayName[0].toUpperCase()
                              : 'U',
                          style: const TextStyle(
                            fontSize: 28,
                            color: Colors.blue,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        displayName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        email,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),

          // Opción: Inicio
          ListTile(
            leading: const Icon(Icons.home),
            title: const Text('Inicio'),
            selected: current == DrawerSection.home,
            selectedTileColor: Theme.of(
              context,
            ).colorScheme.primary.withOpacity(0.1),
            onTap: () {
              Navigator.pop(context);
              if (current != DrawerSection.home) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const HomeScreen()),
                  (route) => false,
                );
              }
            },
          ),

          // Opción: Mis publicaciones
          ListTile(
            leading: const Icon(Icons.inventory),
            title: const Text('Mis publicaciones'),
            selected: current == DrawerSection.myListings,
            selectedTileColor: Theme.of(
              context,
            ).colorScheme.primary.withOpacity(0.1),
            onTap: () {
              Navigator.pop(context);
              if (current != DrawerSection.myListings) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const MyListingsScreen(),
                  ),
                );
              }
            },
          ),

          // Opción: Nueva publicación
          ListTile(
            leading: const Icon(Icons.add_circle),
            title: const Text('Nueva publicación'),
            selected: current == DrawerSection.publish,
            selectedTileColor: Theme.of(
              context,
            ).colorScheme.primary.withOpacity(0.1),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const PublishScreen()),
              );
            },
          ),

          // Opción: Chats
          ListTile(
            leading: const Icon(Icons.chat),
            title: const Text('Chats'),
            trailing: Consumer<ChatProvider>(
              builder: (_, chat, __) {
                final unread = chat.totalUnread;
                if (unread <= 0) return const SizedBox.shrink();
                return Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '$unread',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                );
              },
            ),
            selected: current == DrawerSection.chats,
            selectedTileColor: Theme.of(
              context,
            ).colorScheme.primary.withOpacity(0.1),
            onTap: () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ChatListScreen()),
              );
            },
          ),

          const Divider(),

          // Opción: Configuración
          ListTile(
            leading: const Icon(Icons.settings),
            title: const Text('Configuración'),
            selected: current == DrawerSection.settings,
            selectedTileColor: Theme.of(
              context,
            ).colorScheme.primary.withOpacity(0.1),
            onTap: () {
              Navigator.pop(context);
              if (current != DrawerSection.settings) {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                );
              }
            },
          ),

          // Opción: Cerrar sesión
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Cerrar sesión'),
            onTap: () async {
              // Cerrar drawer primero para evitar superposiciones
              Navigator.pop(context);

              // Ejecutar signOut vía AuthProvider
              final auth = Provider.of<AuthProvider>(context, listen: false);
              await auth.signOut();

              // Dar feedback al usuario
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Sesión cerrada'),
                    behavior: SnackBarBehavior.floating,
                    duration: Duration(seconds: 2),
                  ),
                );
              }

              // No es necesario navegar: el Consumer en main escucha el estado
              // y mostrará automáticamente LoginScreen tras cerrar sesión.
            },
          ),
        ],
      ),
    );
  }
}
