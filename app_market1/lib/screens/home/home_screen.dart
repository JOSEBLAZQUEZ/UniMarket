import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../constants/product_constants.dart';
import '../../widgets/custom_app_bar.dart';
import '../../widgets/custom_drawer.dart';
import 'product_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final SupabaseClient _client = Supabase.instance.client;

  // Estado de búsqueda y filtros
  bool _searchOpen = false;
  final TextEditingController _searchCtrl = TextEditingController();
  final TextEditingController _minPriceCtrl = TextEditingController();
  final TextEditingController _maxPriceCtrl = TextEditingController();
  Timer? _debounce;
  Timer? _priceDebounce;
  List<String> _history = [];

  String? _selectedCategory;
  double? _minPrice;
  double? _maxPrice;
  String? _condition; // 'nuevo' | 'usado' | 'reacondicionado'
  String _sort = 'recent'; // recent | price_asc | price_desc

  // Datos
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  // Mantener sin errores visibles: cuando algo falle, mostramos estado vacío
  // Sin mostrar errores en UI: se mostrará estado vacío si algo falla

  // Categorías cacheadas para filtros (priorizando Alimentos y Servicios)
  List<String> _categories = ProductConstants.categorias;

  static const _kHistoryKey = 'search_history';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      key: _scaffoldKey,
      appBar: CustomAppBar(
        onMenuPressed: () {
          _scaffoldKey.currentState?.openDrawer();
        },
        onSearchPressed: () {
          setState(() => _searchOpen = !_searchOpen);
        },
        onFilterPressed: () {
          _mostrarFiltros();
        },
      ),
      drawer: const CustomDrawer(current: DrawerSection.home),
      body: Column(
        children: [
          // Barra de búsqueda animada
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeInOut,
            child: _searchOpen
                ? Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                        child: TextField(
                          controller: _searchCtrl,
                          decoration: InputDecoration(
                            hintText: 'Buscar por nombre o descripción',
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: _searchCtrl.text.isNotEmpty
                                ? IconButton(
                                    icon: const Icon(Icons.clear),
                                    onPressed: () {
                                      _searchCtrl.clear();
                                      _onSearchChanged('');
                                    },
                                  )
                                : null,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onChanged: _onSearchChanged,
                          textInputAction: TextInputAction.search,
                          onSubmitted: _applySearch,
                        ),
                      ),
                      // Historial cuando está vacío el campo
                      AnimatedCrossFade(
                        duration: const Duration(milliseconds: 200),
                        crossFadeState: _searchCtrl.text.isEmpty
                            ? CrossFadeState.showFirst
                            : CrossFadeState.showSecond,
                        firstChild: _buildHistory(),
                        secondChild: const SizedBox.shrink(),
                      ),
                    ],
                  )
                : const SizedBox.shrink(),
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _items.isEmpty
                  ? _buildEmptyState()
                  : RefreshIndicator(
                      onRefresh: () async {
                        await _reloadProducts();
                      },
                      child: _buildProductGrid(),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductGrid() {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.75,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
      ),
      itemCount: _items.length,
      itemBuilder: (context, index) {
        final row = _items[index];
        final titulo =
            (row['nombre'] as String?) ??
            (row['title'] as String?) ??
            'Producto';
        final precio =
            (row['precio'] as num?)?.toDouble() ??
            (row['price'] as num?)?.toDouble() ??
            0.0;
        String? imagen;
        final images = row['imagenes_url'] ?? row['images'];
        if (images is List && images.isNotEmpty && images.first is String) {
          imagen = images.first as String;
        }
        final producto = {
          'id': row['id'],
          'titulo': titulo,
          'precio': precio,
          'imagen': imagen ?? '',
          'descripcion':
              (row['descripcion'] as String?) ??
              (row['description'] as String?) ??
              '',
          'vendedor_id': row['vendedor_id'],
          'vendido': row['vendido'] == true || row['vendido'] == 1,
        };
        return _buildProductCard(producto);
      },
    );
  }

  Widget _buildProductCard(Map<String, dynamic> producto) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () async {
        final result = await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ProductDetailScreen(producto: producto),
          ),
        );

        // Si el producto fue editado, recargar la lista
        if (result == true) {
          _reloadProducts();
        }
      },
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Stack(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(12),
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(12),
                      ),
                      child:
                          producto['imagen'] != null &&
                              producto['imagen'].toString().isNotEmpty
                          ? Image.network(
                              producto['imagen'],
                              fit: BoxFit.cover,
                              width: double.infinity,
                              errorBuilder: (_, __, ___) => const Center(
                                child: Icon(
                                  Icons.broken_image,
                                  size: 50,
                                  color: Colors.grey,
                                ),
                              ),
                              loadingBuilder:
                                  (context, child, loadingProgress) {
                                    if (loadingProgress == null) return child;
                                    return const Center(
                                      child: CircularProgressIndicator(),
                                    );
                                  },
                            )
                          : const Center(
                              child: Icon(
                                Icons.image,
                                size: 50,
                                color: Colors.grey,
                              ),
                            ),
                    ),
                  ),
                  // Etiqueta "Vendido"
                  if (producto['vendido'] == true)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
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
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    producto['titulo'],
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '\$${producto['precio'].toStringAsFixed(2)}',
                    style: const TextStyle(
                      color: Colors.green,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _mostrarFiltros() {
    // Inicializar controladores con valores actuales
    _minPriceCtrl.text = _minPrice?.toStringAsFixed(0) ?? '';
    _maxPriceCtrl.text = _maxPrice?.toStringAsFixed(0) ?? '';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.7,
          minChildSize: 0.5,
          maxChildSize: 0.95,
          builder: (_, controller) => Padding(
            padding: const EdgeInsets.all(16),
            child: ListView(
              controller: controller,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Filtros',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Categoría
                FutureBuilder<List<String>>(
                  future: _loadCategories(),
                  builder: (context, snap) {
                    final cats = snap.data ?? _categories;
                    // Priorizar categorías principales usando constantes
                    final prioritized = _prioritizeCategories(cats);
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Categoría',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ChoiceChip(
                              label: const Text('Todas'),
                              selected: _selectedCategory == null,
                              onSelected: (selected) {
                                setModalState(() {
                                  _selectedCategory = null;
                                });
                                setState(() {});
                                _reloadProducts();
                              },
                            ),
                            for (final c in prioritized)
                              ChoiceChip(
                                label: Text(c),
                                selected: _selectedCategory == c,
                                onSelected: (selected) {
                                  setModalState(() {
                                    _selectedCategory = selected ? c : null;
                                  });
                                  setState(() {});
                                  _reloadProducts();
                                },
                              ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 8),
                // Rango de precio
                const Text(
                  'Rango de precio',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _minPriceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Mínimo',
                          hintText: '0',
                          prefixText: '\$',
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (v) {
                          final val = double.tryParse(v);
                          if (val != null && val >= 0 && val <= 100000) {
                            setModalState(() {
                              _minPrice = val;
                            });
                          } else if (v.isEmpty) {
                            setModalState(() {
                              _minPrice = null;
                            });
                          }
                          // Aplicar filtro automáticamente después de 800ms
                          _priceDebounce?.cancel();
                          _priceDebounce = Timer(
                            const Duration(milliseconds: 800),
                            () {
                              setState(() {});
                              _reloadProducts();
                            },
                          );
                        },
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Text('—'),
                    ),
                    Expanded(
                      child: TextField(
                        controller: _maxPriceCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Máximo',
                          hintText: '100,000',
                          prefixText: '\$',
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (v) {
                          final val = double.tryParse(v);
                          if (val != null && val >= 0 && val <= 100000) {
                            setModalState(() {
                              _maxPrice = val;
                            });
                          } else if (v.isEmpty) {
                            setModalState(() {
                              _maxPrice = null;
                            });
                          }
                          // Aplicar filtro automáticamente después de 800ms
                          _priceDebounce?.cancel();
                          _priceDebounce = Timer(
                            const Duration(milliseconds: 800),
                            () {
                              setState(() {});
                              _reloadProducts();
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Rango: \$0 - \$100,000',
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 8),
                // Condición
                const Text(
                  'Condición',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Todas'),
                      selected: _condition == null,
                      onSelected: (selected) {
                        setModalState(() {
                          _condition = null;
                        });
                        setState(() {});
                        _reloadProducts();
                      },
                    ),
                    ...ProductConstants.condiciones.entries.map(
                      (entry) => ChoiceChip(
                        label: Text(
                          entry.key,
                        ), // Label en UI: 'Nuevo', 'Usado', etc.
                        selected: _condition == entry.value,
                        onSelected: (selected) {
                          setModalState(() {
                            _condition = selected
                                ? entry.value
                                : null; // Valor de BD: 'nuevo', 'usado', etc.
                          });
                          setState(() {});
                          _reloadProducts();
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 8),
                // Orden
                const Text(
                  'Ordenar por',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: _sort,
                  decoration: const InputDecoration(
                    border: OutlineInputBorder(),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'recent',
                      child: Text('Más recientes'),
                    ),
                    DropdownMenuItem(
                      value: 'price_asc',
                      child: Text('Precio: menor a mayor'),
                    ),
                    DropdownMenuItem(
                      value: 'price_desc',
                      child: Text('Precio: mayor a menor'),
                    ),
                  ],
                  onChanged: (v) {
                    setModalState(() {
                      _sort = v ?? 'recent';
                    });
                    setState(() {});
                    _reloadProducts();
                  },
                ),
                const SizedBox(height: 24),
                // Botones de acción
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          setModalState(() {
                            _selectedCategory = null;
                            _minPrice = null;
                            _maxPrice = null;
                            _condition = null;
                            _sort = 'recent';
                            _minPriceCtrl.clear();
                            _maxPriceCtrl.clear();
                          });
                          setState(() {
                            _selectedCategory = null;
                            _minPrice = null;
                            _maxPrice = null;
                            _condition = null;
                            _sort = 'recent';
                          });
                          _reloadProducts();
                        },
                        icon: const Icon(Icons.clear_all),
                        label: const Text('Limpiar todo'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        icon: const Icon(Icons.close),
                        label: const Text('Cerrar'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Center(
                  child: Text(
                    'Prioridad: Alimentos y Servicios',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    final hasFilters = _hasActiveFilters();
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(hasFilters ? Icons.search_off : Icons.inbox, size: 48),
            const SizedBox(height: 8),
            Text(hasFilters ? 'Sin resultados' : 'No hay publicaciones'),
            const SizedBox(height: 8),
            if (hasFilters)
              OutlinedButton.icon(
                onPressed: () {
                  _searchCtrl.clear();
                  setState(() {
                    _selectedCategory = null;
                    _minPrice = null;
                    _maxPrice = null;
                    _condition = null;
                    _sort = 'recent';
                  });
                  _reloadProducts();
                },
                icon: const Icon(Icons.refresh),
                label: const Text('Limpiar y recargar'),
              ),
          ],
        ),
      ),
    );
  }

  bool _hasActiveFilters() {
    final term = _searchCtrl.text.trim();
    return term.isNotEmpty ||
        _selectedCategory != null ||
        _minPrice != null ||
        _maxPrice != null ||
        _condition != null ||
        _sort != 'recent';
  }

  Widget _buildHistory() {
    if (_history.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Búsquedas recientes'),
              TextButton.icon(
                onPressed: _clearHistory,
                icon: const Text('🗑'),
                label: const Text('Borrar historial'),
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final term in _history)
                ActionChip(
                  label: Text(term),
                  onPressed: () {
                    _searchCtrl.text = term;
                    _applySearch(term);
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    _history = prefs.getStringList(_kHistoryKey) ?? [];
    setState(() {});
  }

  Future<void> _saveToHistory(String term) async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_kHistoryKey) ?? [];
    final t = term.trim();
    if (t.isEmpty) return;
    list.removeWhere((e) => e.toLowerCase() == t.toLowerCase());
    list.insert(0, t);
    // Limitar a 10
    while (list.length > 10) {
      list.removeLast();
    }
    await prefs.setStringList(_kHistoryKey, list);
    _history = list;
    setState(() {});
  }

  Future<void> _clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kHistoryKey);
    _history = [];
    setState(() {});
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      // No buscamos al escribir si está vacío: mostrar historial
      if (value.trim().isEmpty) {
        setState(() {});
        _reloadProducts();
      }
    });
  }

  void _applySearch(String value) {
    final term = value.trim();
    _saveToHistory(term);
    _reloadProducts();
  }

  Future<List<String>> _loadCategories() async {
    // Usar todas las categorías disponibles desde las constantes
    // No importa si no hay productos publicados, eventualmente los habrá
    _categories = _prioritizeCategories(ProductConstants.categorias.toList());
    return _categories;
  }

  /// Prioriza las categorías principales al inicio de la lista
  List<String> _prioritizeCategories(List<String> cats) {
    final result = <String>[];

    // Agregar categorías prioritarias primero (en orden)
    for (final priority in ProductConstants.categoriasPrioritarias) {
      if (cats.contains(priority)) {
        result.add(priority);
      }
    }

    // Agregar el resto de categorías
    for (final cat in cats) {
      if (!ProductConstants.categoriasPrioritarias.contains(cat)) {
        result.add(cat);
      }
    }

    return result;
  }

  @override
  void initState() {
    super.initState();
    _loadHistory();
    _reloadProducts();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _priceDebounce?.cancel();
    _searchCtrl.dispose();
    _minPriceCtrl.dispose();
    _maxPriceCtrl.dispose();
    super.dispose();
  }

  Future<void> _reloadProducts() async {
    setState(() {
      _loading = true;
    });
    try {
      final term = _searchCtrl.text.trim();
      var query = _client
          .from('productos')
          .select(
            'id,nombre,descripcion,precio,imagenes_url,categoria,condicion,fecha_publicacion,vendedor_id,vendido',
          );
      // No filtrar vendidos, mostrarlos con etiqueta

      // Búsqueda por nombre o descripción
      if (term.isNotEmpty) {
        query = query.or('nombre.ilike.%$term%,descripcion.ilike.%$term%');
      }
      // Filtros
      if (_selectedCategory != null) {
        query = query.eq('categoria', _selectedCategory);
      }
      if (_minPrice != null) {
        query = query.gte('precio', _minPrice);
      }
      if (_maxPrice != null) {
        query = query.lte('precio', _maxPrice);
      }
      if (_condition != null) {
        query = query.eq('condicion', _condition);
      }
      // Orden (aplicar sin reasignar tipo)
      final ordered = (() {
        switch (_sort) {
          case 'price_asc':
            return query.order('precio', ascending: true);
          case 'price_desc':
            return query.order('precio', ascending: false);
          case 'recent':
          default:
            return query.order('fecha_publicacion', ascending: false);
        }
      })();

      final resp = await ordered.execute();
      // Manejar respuesta no exitosa (por ejemplo, sin sesión) como vacío
      final status =
          (resp as dynamic).status as int?; // acceso blando por compatibilidad
      if (status != null && status >= 400) {
        setState(() {
          _items = [];
          _loading = false;
        });
        return;
      }
      final data = resp.data as List<dynamic>?;
      final list = data == null
          ? <Map<String, dynamic>>[]
          : data.map((e) => Map<String, dynamic>.from(e as Map)).toList();

      setState(() {
        _items = list;
        _loading = false;
      });
    } catch (e) {
      // En caso de error, mostramos estado vacío en lugar de error en pantalla
      // (opcional: registrar en consola)
      // ignore: avoid_print
      print('Home _reloadProducts error: $e');
      setState(() {
        _items = [];
        _loading = false;
      });
    }
  }
}
