import 'package:supabase_flutter/supabase_flutter.dart';

void main() async {
  // Inicializar Supabase con tus credenciales
  await Supabase.initialize(
    url: 'TU_SUPABASE_URL',
    anonKey: 'TU_SUPABASE_ANON_KEY',
  );

  final client = Supabase.instance.client;

  // Primero, obtener el usuario actual
  final user = client.auth.currentUser;
  print('👤 Usuario actual:');
  print('   ID: ${user?.id}');
  print('   Email: ${user?.email}');
  print('');

  if (user == null) {
    print('❌ No hay usuario autenticado');
    return;
  }

  // Consultar todos los productos
  print('📋 Consultando TODOS los productos:');
  final allProducts = await client
      .from('productos')
      .select('id, nombre, vendedor_id, fecha_publicacion')
      .execute();

  final allData = allProducts.data as List<dynamic>?;
  print('   Total productos en BD: ${allData?.length ?? 0}');

  if (allData != null && allData.isNotEmpty) {
    for (var p in allData) {
      print('   - ${p['nombre']} (vendedor_id: ${p['vendedor_id']})');
    }
  }
  print('');

  // Consultar productos del usuario actual
  print('🔍 Consultando productos del usuario ${user.id}:');
  final myProducts = await client
      .from('productos')
      .select('id, nombre, vendedor_id, fecha_publicacion')
      .eq('vendedor_id', user.id)
      .execute();

  final myData = myProducts.data as List<dynamic>?;
  print('   Mis productos: ${myData?.length ?? 0}');

  if (myData != null && myData.isNotEmpty) {
    for (var p in myData) {
      print('   - ${p['nombre']} (ID: ${p['id']})');
    }
  } else {
    print('   ⚠️ No se encontraron productos para este usuario');
  }
}
