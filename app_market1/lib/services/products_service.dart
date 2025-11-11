import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'dart:io' show File;

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class ProductsService {
  // Bucket para imágenes de productos
  static const String bucket = 'productos';
  final SupabaseClient _client = Supabase.instance.client;

  Future<List<String>> uploadImages({
    required List<XFile> images,
    required String uid,
  }) async {
    if (images.isEmpty) return [];

    final rand = Random();
    final urls = <String>[];

    for (final img in images) {
      final ext = _extFromPath(img.name);
      final path =
          '$uid/${DateTime.now().millisecondsSinceEpoch}_${rand.nextInt(1 << 32)}$ext';
      if (kIsWeb) {
        final bytes = await img.readAsBytes();
        await _uploadBytes(path, bytes);
      } else {
        await _uploadFile(path, File(img.path));
      }
      final publicUrl = _client.storage.from(bucket).getPublicUrl(path);
      urls.add(publicUrl);
    }
    return urls;
  }

  Future<void> _uploadFile(String path, File file) async {
    final storage = _client.storage.from(bucket);
    await storage.upload(path, file);
  }

  Future<void> _uploadBytes(String path, Uint8List bytes) async {
    final storage = _client.storage.from(bucket);
    await storage.uploadBinary(path, bytes);
  }

  Future<Map<String, dynamic>> createProduct({
    required String title,
    required String description,
    required double price,
    required List<String> imageUrls,
    required String sellerId,
    String? category,
    String? condition,
  }) async {
    // Inserta en tabla productos con columnas en español
    final payload = {
      'nombre': title,
      'descripcion': description,
      'precio': price,
      'imagenes_url': imageUrls,
      'vendedor_id': sellerId,
      'categoria': category ?? 'General',
      'condicion':
          condition ??
          'nuevo', // Valor por defecto en minúsculas según CHECK constraint
      'fecha_publicacion': DateTime.now().toIso8601String(),
    };

    final resp = await _client
        .from('productos')
        .insert(payload)
        .select()
        .single()
        .execute();
    final status = (resp as dynamic).status as int?;
    if (status != null && status >= 400) {
      throw Exception('No se pudo crear el producto (HTTP $status)');
    }
    final data = resp.data as Map<String, dynamic>?;
    if (data == null) {
      throw Exception('Respuesta vacía al crear producto');
    }
    return data;
  }

  String _extFromPath(String name) {
    final dot = name.lastIndexOf('.');
    if (dot == -1) return '';
    return name.substring(dot);
  }
}
