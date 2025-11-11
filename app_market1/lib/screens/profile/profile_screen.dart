import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/custom_drawer.dart';
import '../home/product_detail_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final SupabaseClient _client;
  Future<List<Map<String, dynamic>>>? _futureProducts;

  @override
  void initState() {
    super.initState();
    _client = Supabase.instance.client;
    _load();
  }

  void _load() {
    final auth = context.read<AuthProvider>();
    final uid = auth.user?.id;
    print('👤 Usuario actual ID: $uid');
    if (uid == null) {
      print('⚠️ UID es null, no se pueden cargar productos');
      return;
    }
    setState(() {
      _futureProducts = _fetchMyProducts(uid);
    });
  }

  Future<List<Map<String, dynamic>>> _fetchMyProducts(String uid) async {
    try {
      // Debug: imprimir el UID
      print('🔍 Buscando productos para vendedor_id: $uid');

      // Primero: Verificar TODOS los productos en la tabla
      final allResp = await _client
          .from('productos')
          .select('id,nombre,vendedor_id')
          .execute();

      final allData = allResp.data as List<dynamic>?;
      print('📊 TOTAL productos en BD: ${allData?.length ?? 0}');
      if (allData != null) {
        for (var p in allData) {
          final match = p['vendedor_id'] == uid ? '✅' : '❌';
          print('   $match ${p['nombre']} (vendedor: ${p['vendedor_id']})');
        }
      }

      // Ahora: Buscar los productos del usuario
      final resp = await _client
          .from('productos')
          .select(
            'id,nombre,precio,imagenes_url,fecha_publicacion,vendedor_id,vendido',
          )
          .eq('vendedor_id', uid)
          .order('fecha_publicacion', ascending: false, nullsFirst: false)
          .execute();

      final data = resp.data as List<dynamic>?;

      // Debug: imprimir cuántos productos se encontraron
      print('✅ Productos del usuario: ${data?.length ?? 0}');
      if (data != null && data.isNotEmpty) {
        print('📦 Primer producto: ${data.first}');
      } else {
        print('⚠️ Query devolvió lista vacía o null');
      }

      if (data == null) return [];
      return data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (e, stackTrace) {
      print('❌ Error al cargar productos: $e');
      print('📍 Stack trace: $stackTrace');
      return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final email = auth.user?.email ?? '';
    final username =
        auth.username ??
        (email.contains('@') ? email.split('@').first : 'usuario');
    final name = auth.fullName ?? username;
    final phone = auth.phone;
    final desc = auth.description;
    final avatarUrl = auth.avatarUrl;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mi perfil'),
        actions: [
          IconButton(
            onPressed: () => Navigator.of(context).pushNamed('/editProfile'),
            icon: const Icon(Icons.edit),
            tooltip: 'Editar perfil',
          ),
        ],
      ),
      drawer: const CustomDrawer(current: DrawerSection.home),
      body: RefreshIndicator(
        onRefresh: () async {
          await auth.updateProfile(
            fullName: auth.fullName ?? name,
            phone: auth.phone,
            avatarUrl: auth.avatarUrl,
            description: auth.description,
          );
          _load();
          setState(() {});
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      radius: 40,
                      backgroundImage:
                          (avatarUrl != null && avatarUrl.isNotEmpty)
                          ? NetworkImage(avatarUrl)
                          : null,
                      child: (avatarUrl == null || avatarUrl.isEmpty)
                          ? Text(
                              name.isNotEmpty ? name[0].toUpperCase() : 'U',
                              style: const TextStyle(fontSize: 28),
                            )
                          : null,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '@$username',
                            style: Theme.of(context).textTheme.bodyMedium
                                ?.copyWith(color: Colors.grey),
                          ),
                          const SizedBox(height: 8),
                          if (phone != null && phone.isNotEmpty)
                            Row(
                              children: [
                                const Icon(Icons.phone, size: 16),
                                const SizedBox(width: 6),
                                Text(phone),
                              ],
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (desc != null && desc.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Acerca de mí',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(desc),
                ],
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Mis productos',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    IconButton(
                      onPressed: () => setState(_load),
                      icon: const Icon(Icons.refresh),
                      tooltip: 'Recargar',
                    ),
                  ],
                ),
                FutureBuilder<List<Map<String, dynamic>>>(
                  future: _futureProducts,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.all(24.0),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    if (snapshot.hasError) {
                      return Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Text(
                          'Error al cargar productos: ${snapshot.error}',
                        ),
                      );
                    }
                    final items = snapshot.data ?? [];

                    // Debug adicional
                    print('🎨 UI: snapshot.hasData = ${snapshot.hasData}');
                    print('🎨 UI: snapshot.data = ${snapshot.data}');
                    print('🎨 UI: items.length = ${items.length}');
                    print('🎨 UI: items.isEmpty = ${items.isEmpty}');

                    if (items.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.all(16.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Aún no has publicado productos.'),
                            const SizedBox(height: 8),
                            // Debug info visible en UI
                            Container(
                              padding: const EdgeInsets.all(8),
                              color: Colors.orange.withOpacity(0.1),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '🔍 Debug Info:',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    'Usuario ID: ${auth.user?.id ?? "null"}',
                                  ),
                                  Text('Email: ${auth.user?.email ?? "null"}'),
                                  const SizedBox(height: 4),
                                  const Text(
                                    'Revisa la consola para más detalles.',
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 8),
                            OutlinedButton.icon(
                              onPressed: () =>
                                  Navigator.of(context).pushNamed('/home'),
                              icon: const Icon(Icons.add),
                              label: const Text('Publicar ahora'),
                            ),
                          ],
                        ),
                      );
                    }

                    return ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final p = items[index];
                        final title =
                            (p['nombre'] as String?) ??
                            (p['title'] as String?) ??
                            'Producto';
                        final price = p['precio'] ?? p['price'];
                        final images = (p['imagenes_url'] as List?)
                            ?.cast<dynamic>()
                            .cast<Object?>();
                        String? firstImageUrl;
                        if (images != null && images.isNotEmpty) {
                          final first = images.first;
                          if (first is String) firstImageUrl = first;
                        }

                        // Transformar datos al formato esperado por ProductDetailScreen
                        final productoTransformado = {
                          'id': p['id'],
                          'titulo': title,
                          'precio': price,
                          'imagen': firstImageUrl ?? '',
                          'descripcion': p['descripcion'] ?? '',
                          'vendedor_id': p['vendedor_id'],
                          'vendido': p['vendido'] == true || p['vendido'] == 1,
                        };

                        return Card(
                          child: ListTile(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ProductDetailScreen(
                                    producto: productoTransformado,
                                  ),
                                ),
                              );
                            },
                            leading: firstImageUrl != null
                                ? ClipRRect(
                                    borderRadius: BorderRadius.circular(6),
                                    child: Image.network(
                                      firstImageUrl,
                                      width: 56,
                                      height: 56,
                                      fit: BoxFit.cover,
                                    ),
                                  )
                                : Container(
                                    width: 56,
                                    height: 56,
                                    decoration: BoxDecoration(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.surfaceVariant,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: const Icon(
                                      Icons.image_not_supported,
                                    ),
                                  ),
                            title: Text(
                              title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: price != null
                                ? Text(
                                    '\$${price is num ? price.toStringAsFixed(2) : price.toString()}',
                                  )
                                : null,
                            trailing: const Icon(Icons.chevron_right),
                          ),
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
