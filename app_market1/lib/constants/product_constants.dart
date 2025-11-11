/// Constantes compartidas para productos
/// Esto asegura coherencia entre publicación, edición y filtros
class ProductConstants {
  // Categorías disponibles
  static const List<String> categorias = [
    'Alimentos',
    'Servicios',
    'Electrónica',
    'Ropa y Accesorios',
    'Libros y Material',
    'Deportes',
    'Hogar',
    'General',
  ];

  // Categorías prioritarias para filtros
  static const List<String> categoriasPrioritarias = ['Alimentos', 'Servicios'];

  // Condiciones disponibles (valores de BD en minúsculas)
  static const Map<String, String> condiciones = {
    'Nuevo': 'nuevo',
    'Usado': 'usado',
    'Reacondicionado': 'reacondicionado',
  };

  // Método helper para obtener el label de una condición de BD
  static String getCondicionLabel(String? dbValue) {
    if (dbValue == null) return 'Desconocido';

    // Buscar la key que tiene este valor
    for (final entry in condiciones.entries) {
      if (entry.value == dbValue) {
        return entry.key;
      }
    }

    // Si no se encuentra, capitalizar la primera letra
    if (dbValue.isEmpty) return 'Desconocido';
    return dbValue[0].toUpperCase() + dbValue.substring(1);
  }

  // Validar que una categoría sea válida
  static bool isValidCategoria(String? categoria) {
    if (categoria == null) return false;
    return categorias.contains(categoria);
  }

  // Validar que una condición sea válida
  static bool isValidCondicion(String? condicion) {
    if (condicion == null) return false;
    return condiciones.values.contains(condicion);
  }

  // Obtener lista de condiciones para BD (valores en minúsculas)
  static List<String> get condicionesDB => condiciones.values.toList();

  // Obtener lista de condiciones para UI (labels capitalizados)
  static List<String> get condicionesUI => condiciones.keys.toList();
}
