import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../widgets/custom_drawer.dart';
import '../../providers/auth_provider.dart';
import '../home/product_detail_screen.dart';

class MyListingsScreen extends StatefulWidget {
  const MyListingsScreen({super.key});

  @override
  State<MyListingsScreen> createState() => _MyListingsScreenState();
}

class _MyListingsScreenState extends State<MyListingsScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late final SupabaseClient _client;
  Future<List<Map<String, dynamic>>>? _futureProducts;

  @override
  void initState() {
    super.initState();
    _client = Supabase.instance.client;
    _loadProducts();
  }

  void _loadProducts() {
    final auth = context.read<AuthProvider>();
    final uid = auth.user?.id;
    if (uid == null) {
      print('⚠️ Usuario no autenticado');
      return;
    }
    setState(() {
      _futureProducts = _fetchMyProducts(uid);
    });
  }

  Future<List<Map<String, dynamic>>> _fetchMyProducts(String uid) async {
    try {
      print('🔍 Cargando productos del usuario: $uid');

      final resp = await _client
          .from('productos')
          .select(
            'id,nombre,precio,imagenes_url,descripcion,fecha_publicacion,vendedor_id,vendido,categoria,condicion',
          )
          .eq('vendedor_id', uid)
          .order('fecha_publicacion', ascending: false, nullsFirst: false);

      final data = resp as List<dynamic>?;
      print('✅ Productos encontrados: ${data?.length ?? 0}');

      if (data == null) return [];
      return data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (e) {
      print('❌ Error al cargar productos: $e');
      return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      appBar: AppBar(
        title: const Text('Mis publicaciones'),
        leading: IconButton(
          icon: const Icon(Icons.menu),
          onPressed: () => _scaffoldKey.currentState?.openDrawer(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadProducts,
            tooltip: 'Recargar',
          ),
        ],
      ),
      drawer: const CustomDrawer(current: DrawerSection.myListings),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _futureProducts,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 72, color: Colors.red[300]),
                  const SizedBox(height: 12),
                  Text(
                    'Error al cargar publicaciones',
                    style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${snapshot.error}',
                    style: TextStyle(fontSize: 14, color: Colors.grey[500]),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }

          final items = snapshot.data ?? [];

          if (items.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.inventory, size: 72, color: Colors.grey[400]),
                  const SizedBox(height: 12),
                  Text(
                    'Aún no tienes publicaciones',
                    style: TextStyle(fontSize: 18, color: Colors.grey[600]),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () {
                      Navigator.of(context).pushNamed('/home');
                    },
                    icon: const Icon(Icons.add),
                    label: const Text('Publicar ahora'),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              _loadProducts();
              // Esperar un poco para que se complete
              await Future.delayed(const Duration(milliseconds: 500));
            },
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              itemBuilder: (context, index) {
                final p = items[index];
                final nombre = (p['nombre'] ?? 'Producto') as String;
                final precio = (p['precio'] as num?)?.toDouble() ?? 0.0;
                final vendido = p['vendido'] == true || p['vendido'] == 1;

                // Obtener primera imagen
                String? firstImageUrl;
                final images = p['imagenes_url'];
                if (images is List && images.isNotEmpty) {
                  firstImageUrl = images.first as String?;
                }

                // Transformar datos al formato esperado por ProductDetailScreen
                final productoTransformado = {
                  'id': p['id'],
                  'titulo': nombre,
                  'precio': precio,
                  'imagen': firstImageUrl ?? '',
                  'descripcion': p['descripcion'] ?? '',
                  'vendedor_id': p['vendedor_id'],
                  'vendido': vendido,
                };

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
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
                    leading: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: firstImageUrl != null && firstImageUrl.isNotEmpty
                          ? Image.network(
                              firstImageUrl,
                              width: 60,
                              height: 60,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                width: 60,
                                height: 60,
                                color: Colors.grey[300],
                                child: const Icon(Icons.broken_image),
                              ),
                            )
                          : Container(
                              width: 60,
                              height: 60,
                              color: Colors.grey[300],
                              child: const Icon(Icons.image),
                            ),
                    ),
                    title: Text(
                      nombre,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text(
                          '\$${precio.toStringAsFixed(2)}',
                          style: const TextStyle(
                            color: Colors.green,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (vendido)
                          Container(
                            margin: const EdgeInsets.only(top: 4),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.red,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'VENDIDO',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                    trailing: const Icon(Icons.chevron_right),
                  ),
                );
              },
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context).pushNamed('/home');
        },
        icon: const Icon(Icons.add),
        label: const Text('Nueva publicación'),
      ),
    );
  }
}
