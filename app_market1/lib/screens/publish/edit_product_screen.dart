import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../constants/product_constants.dart';

class EditProductScreen extends StatefulWidget {
  const EditProductScreen({super.key});

  @override
  State<EditProductScreen> createState() => _EditProductScreenState();
}

class _EditProductScreenState extends State<EditProductScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tituloController = TextEditingController();
  final _descripcionController = TextEditingController();
  final _precioController = TextEditingController();
  final _client = Supabase.instance.client;

  String? _productId;
  String? _selectedCategoria;
  String? _selectedCondicion;
  bool _vendido = false;
  bool _loading = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_productId == null) {
      final producto =
          ModalRoute.of(context)!.settings.arguments as Map<String, dynamic>?;
      if (producto != null) {
        _productId = producto['id']?.toString();
        _loadProductData();
      }
    }
  }

  Future<void> _loadProductData() async {
    if (_productId == null) return;

    try {
      final resp = await _client
          .from('productos')
          .select('nombre,descripcion,precio,categoria,condicion,vendido')
          .eq('id', _productId!)
          .single()
          .execute();

      final data = resp.data as Map<String, dynamic>?;
      if (data != null && mounted) {
        setState(() {
          _tituloController.text = data['nombre']?.toString() ?? '';
          _descripcionController.text = data['descripcion']?.toString() ?? '';
          _precioController.text = data['precio']?.toString() ?? '';
          _selectedCategoria = data['categoria']?.toString();
          _selectedCondicion = data['condicion']?.toString();
          _vendido = data['vendido'] == true || data['vendido'] == 1;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error al cargar producto: $e')));
      }
    }
  }

  @override
  void dispose() {
    _tituloController.dispose();
    _descripcionController.dispose();
    _precioController.dispose();
    super.dispose();
  }

  Future<void> _guardarCambios() async {
    if (!_formKey.currentState!.validate()) return;
    if (_productId == null) return;

    setState(() => _loading = true);

    try {
      final payload = {
        'nombre': _tituloController.text.trim(),
        'descripcion': _descripcionController.text.trim(),
        'precio': double.tryParse(_precioController.text.trim()) ?? 0.0,
        'categoria': _selectedCategoria ?? 'General',
        'condicion': _selectedCondicion ?? 'nuevo',
        'vendido': _vendido,
      };

      await _client
          .from('productos')
          .update(payload)
          .eq('id', _productId!)
          .execute();

      if (!mounted) return;
      Navigator.pop(context, true); // Retornar true para indicar actualización
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Producto actualizado')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error al actualizar: $e')));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Editar publicación'),
        actions: [
          if (_loading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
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
              const SizedBox(height: 16),

              // Switch para marcar como vendido
              Card(
                child: SwitchListTile(
                  title: const Text('Marcar como vendido'),
                  subtitle: const Text(
                    'El producto ya no aparecerá en las búsquedas activas',
                  ),
                  value: _vendido,
                  onChanged: (value) {
                    setState(() {
                      _vendido = value;
                    });
                  },
                  secondary: Icon(
                    _vendido ? Icons.check_circle : Icons.shopping_bag,
                    color: _vendido ? Colors.green : null,
                  ),
                ),
              ),
              const SizedBox(height: 24),

              // Botón de guardar
              ElevatedButton(
                onPressed: _loading ? null : _guardarCambios,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: _loading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Colors.white,
                          ),
                        ),
                      )
                    : const Text(
                        'Guardar cambios',
                        style: TextStyle(fontSize: 16),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
