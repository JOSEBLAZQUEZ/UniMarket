import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../chat/chat_detail_screen.dart';
import '../../providers/auth_provider.dart';

class ProductDetailScreen extends StatefulWidget {
  final Map<String, dynamic> producto;
  const ProductDetailScreen({super.key, required this.producto});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  late Map<String, dynamic> _currentProducto;
  final _client = Supabase.instance.client;
  bool _wasUpdated = false; // Flag para indicar si hubo actualización

  @override
  void initState() {
    super.initState();
    _currentProducto = Map.from(widget.producto);
  }

  Future<void> _reloadProduct() async {
    final productId = _currentProducto['id'];
    if (productId == null) return;

    try {
      final resp = await _client
          .from('productos')
          .select(
            'id,nombre,precio,imagenes_url,descripcion,vendedor_id,vendido',
          )
          .eq('id', productId)
          .single();

      final data = resp as Map<String, dynamic>;

      setState(() {
        // Actualizar con datos frescos de la BD
        _currentProducto = {
          'id': data['id'],
          'titulo': data['nombre'],
          'precio': data['precio'],
          'descripcion': data['descripcion'],
          'vendedor_id': data['vendedor_id'],
          'vendido': data['vendido'],
        };

        // Manejar imagen
        if (data['imagenes_url'] is List &&
            (data['imagenes_url'] as List).isNotEmpty) {
          _currentProducto['imagen'] = (data['imagenes_url'] as List).first;
        }
      });
    } catch (e) {
      print('Error al recargar producto: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    // Soportar ambos nombres de campos (español e inglés) para compatibilidad
    final titulo =
        (_currentProducto['nombre'] ?? _currentProducto['titulo']) as String? ??
        'Producto';
    final precio = (_currentProducto['precio'] as num?)?.toDouble() ?? 0.0;
    final descripcion = _currentProducto['descripcion'] as String? ?? '';

    // Manejar imagenes_url como array o imagen como string
    String? imagen;
    if (_currentProducto['imagenes_url'] != null) {
      final imagenesUrl = _currentProducto['imagenes_url'];
      if (imagenesUrl is List && imagenesUrl.isNotEmpty) {
        imagen = imagenesUrl.first as String?;
      } else if (imagenesUrl is String) {
        imagen = imagenesUrl;
      }
    } else if (_currentProducto['imagen'] != null) {
      imagen = _currentProducto['imagen'] as String?;
    }

    final vendedorId = _currentProducto['vendedor_id'] as String?;
    final vendido =
        _currentProducto['vendido'] == true || _currentProducto['vendido'] == 1;
    final currentUserId = context.watch<AuthProvider>().user?.id;
    final isOwnProduct = vendedorId != null && vendedorId == currentUserId;

    return WillPopScope(
      onWillPop: () async {
        // Devolver true si hubo actualización para que HomeScreen recargue
        Navigator.pop(context, _wasUpdated);
        return false; // Prevenir el pop automático porque ya lo hicimos
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(titulo),
          actions: isOwnProduct
              ? [
                  IconButton(
                    icon: const Icon(Icons.edit),
                    tooltip: 'Editar publicación',
                    onPressed: () async {
                      final result = await Navigator.pushNamed(
                        context,
                        '/editProduct',
                        arguments: _currentProducto,
                      );

                      // Si se editó el producto, recargar datos
                      if (result == true) {
                        _wasUpdated = true; // Marcar que hubo actualización
                        await _reloadProduct();
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Producto actualizado'),
                              duration: Duration(seconds: 2),
                            ),
                          );
                        }
                      }
                    },
                  ),
                ]
              : null,
        ),
        body: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Imagen principal
              AspectRatio(
                aspectRatio: 1.5,
                child: Container(
                  color: Colors.grey[200],
                  child: imagen != null && imagen.isNotEmpty
                      ? Image.network(imagen, fit: BoxFit.cover)
                      : const Center(
                          child: Icon(
                            Icons.image,
                            size: 72,
                            color: Colors.grey,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 16),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      titulo,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text(
                          '\$${precio.toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontSize: 20,
                            color: Colors.green,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (vendido) ...[
                          const SizedBox(width: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.red,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'VENDIDO',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Descripción',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      descripcion.isNotEmpty
                          ? descripcion
                          : 'El vendedor no proporcionó una descripción detallada.',
                      style: TextStyle(fontSize: 14, color: Colors.grey[800]),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
        bottomNavigationBar: isOwnProduct
            ? null
            : SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            // TODO: Añadir a favoritos
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Añadido a favoritos'),
                              ),
                            );
                          },
                          icon: const Icon(Icons.favorite_border),
                          label: const Text('Favorito'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () async {
                            final vendedorId =
                                _currentProducto['vendedor_id'] as String?;
                            final myUid = _client.auth.currentUser?.id;

                            if (vendedorId == null || myUid == null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Error al iniciar chat'),
                                ),
                              );
                              return;
                            }

                            if (vendedorId == myUid) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'No puedes contactarte a ti mismo',
                                  ),
                                ),
                              );
                              return;
                            }

                            // Obtener nombre del vendedor
                            String vendedorNombre = 'Vendedor';
                            try {
                              final resp = await _client
                                  .from('perfiles')
                                  .select('nombre')
                                  .eq('id', vendedorId)
                                  .maybeSingle();
                              if (resp != null) {
                                vendedorNombre = resp['nombre'] ?? 'Vendedor';
                              }
                            } catch (e) {
                              // Usar nombre por defecto
                            }

                            // Generar chatId único por producto y usuarios
                            // Formato: userId1_userId2_productoId
                            final ids = [myUid, vendedorId]..sort();
                            final productoId =
                                _currentProducto['id'] as String?;

                            if (productoId == null) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Error: ID de producto no válido',
                                  ),
                                ),
                              );
                              return;
                            }

                            final chatId = '${ids[0]}_${ids[1]}_$productoId';

                            if (!mounted) return;
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => ChatDetailScreen(
                                  participantName: vendedorNombre,
                                  chatId: chatId,
                                  productoId: productoId,
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.chat_bubble_outline),
                          label: const Text('Contactar'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ), // Cierre del WillPopScope
    );
  }
}
