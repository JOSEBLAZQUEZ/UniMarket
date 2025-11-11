import 'dart:io' show File;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:async';
import 'package:provider/provider.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../constants/product_constants.dart';
import '../../widgets/custom_drawer.dart';
import '../../providers/auth_provider.dart';
import '../../services/products_service.dart';

class PublishScreen extends StatefulWidget {
  const PublishScreen({super.key});

  @override
  State<PublishScreen> createState() => _PublishScreenState();
}

class _PublishScreenState extends State<PublishScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tituloController = TextEditingController();
  final _descripcionController = TextEditingController();
  final _precioController = TextEditingController();
  final List<XFile> _images = [];
  final ImagePicker _picker = ImagePicker();

  // Categorías y condición
  String? _selectedCategoria;
  String? _selectedCondicion;

  @override
  void dispose() {
    _tituloController.dispose();
    _descripcionController.dispose();
    _precioController.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    // Solicitar permisos de fotos/galería (Android 13+ y iOS)
    final status = await Permission.photos.request();
    if (!status.isGranted) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Permiso de fotos denegado')),
      );
      return;
    }

    final files = await _picker.pickMultiImage(imageQuality: 85);
    if (files.isNotEmpty) {
      setState(() {
        _images.clear();
        _images.addAll(files);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Nueva Publicación')),
      drawer: const CustomDrawer(current: DrawerSection.publish),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Área para agregar fotos
              InkWell(
                onTap: _pickImages,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  height: 200,
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey),
                  ),
                  child: _images.isEmpty
                      ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_photo_alternate,
                              size: 60,
                              color: Colors.grey[600],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Agregar fotos',
                              style: TextStyle(color: Colors.grey[600]),
                            ),
                          ],
                        )
                      : ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.all(12),
                          itemBuilder: (_, i) => ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: kIsWeb
                                ? Image.network(
                                    _images[i].path,
                                    fit: BoxFit.cover,
                                    width: 160,
                                    height: 200,
                                  )
                                : Image.file(
                                    File(_images[i].path),
                                    fit: BoxFit.cover,
                                    width: 160,
                                    height: 200,
                                  ),
                          ),
                          separatorBuilder: (_, __) =>
                              const SizedBox(width: 12),
                          itemCount: _images.length,
                        ),
                ),
              ),
              const SizedBox(height: 24),

              // Campo de título
              TextFormField(
                controller: _tituloController,
                decoration: const InputDecoration(
                  labelText: 'Título del producto',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.title),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Por favor ingresa un título';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Campo de descripción
              TextFormField(
                controller: _descripcionController,
                decoration: const InputDecoration(
                  labelText: 'Descripción',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.description),
                ),
                maxLines: 4,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Por favor ingresa una descripción';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Campo de precio
              TextFormField(
                controller: _precioController,
                decoration: const InputDecoration(
                  labelText: 'Precio',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.attach_money),
                ),
                keyboardType: TextInputType.number,
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Por favor ingresa un precio';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Selector de categoría
              DropdownButtonFormField<String>(
                value: _selectedCategoria,
                decoration: const InputDecoration(
                  labelText: 'Categoría',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.category),
                ),
                items: ProductConstants.categorias.map((cat) {
                  return DropdownMenuItem(value: cat, child: Text(cat));
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedCategoria = value;
                  });
                },
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Selecciona una categoría';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),

              // Selector de condición
              DropdownButtonFormField<String>(
                value: _selectedCondicion,
                decoration: const InputDecoration(
                  labelText: 'Condición',
                  border: OutlineInputBorder(),
                  prefixIcon: Icon(Icons.info_outline),
                ),
                items: ProductConstants.condiciones.entries.map((entry) {
                  return DropdownMenuItem(
                    value: entry.value, // Valor de BD: 'nuevo', 'usado', etc.
                    child: Text(
                      entry.key,
                    ), // Label en UI: 'Nuevo', 'Usado', etc.
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedCondicion = value;
                  });
                },
                validator: (value) {
                  if (value == null || value.isEmpty) {
                    return 'Selecciona la condición';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              // Botón de publicar
              ElevatedButton(
                onPressed: _onPublish,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text('Publicar', style: TextStyle(fontSize: 16)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _onPublish() async {
    if (!_formKey.currentState!.validate()) return;
    final uid = context.read<AuthProvider>().user?.id;
    if (uid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Debes iniciar sesión para publicar')),
      );
      return;
    }

    final title = _tituloController.text.trim();
    final description = _descripcionController.text.trim();
    final price = double.tryParse(_precioController.text.trim()) ?? 0.0;
    if (price <= 0) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Ingresa un precio válido')));
      return;
    }

    // Modal de progreso
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _PublishingDialog(),
    );

    try {
      final service = ProductsService();
      // 1) Subir imágenes (opcional, puede ser vacío)
      final urls = await service
          .uploadImages(images: List<XFile>.from(_images), uid: uid)
          .timeout(const Duration(minutes: 2));

      // 2) Crear producto en DB
      await service
          .createProduct(
            title: title,
            description: description,
            price: price,
            imageUrls: urls,
            sellerId: uid,
            category: _selectedCategoria,
            condition: _selectedCondicion,
          )
          .timeout(const Duration(seconds: 30));

      if (!mounted) return;
      Navigator.of(context).pop(); // cerrar diálogo
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('¡Producto publicado!')));
      // Limpiar formulario
      setState(() {
        _tituloController.clear();
        _descripcionController.clear();
        _precioController.clear();
        _images.clear();
        _selectedCategoria = null;
        _selectedCondicion = null;
      });
    } on TimeoutException {
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('La publicación tardó demasiado. Intenta de nuevo.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      Navigator.of(context).pop();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('No se pudo publicar: $e')));
    }
  }
}

class _PublishingDialog extends StatelessWidget {
  const _PublishingDialog();

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      content: Row(
        children: const [
          SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 3),
          ),
          SizedBox(width: 16),
          Expanded(child: Text('Publicando...')),
        ],
      ),
    );
  }
}
