import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/mensaje.dart';

class MensajesService {
  final SupabaseClient _client = Supabase.instance.client;

  Future<List<Mensaje>> fetchMensajes(String chatId, {int limit = 100}) async {
    // chatId puede ser:
    // - Formato nuevo: "userId1_userId2_productoId" (3 partes)
    // - Formato antiguo: "userId1_userId2" (2 partes) - para compatibilidad
    final ids = chatId.split('_');
    print('🔍 fetchMensajes - chatId: $chatId, partes: ${ids.length}');

    if (ids.length < 2) {
      print(
        '⚠️ ChatId inválido: $chatId (esperado al menos 2 partes, recibido ${ids.length})',
      );
      return []; // Retornar lista vacía si el formato no es correcto
    }

    final userId1 = ids[0];
    final userId2 = ids[1];
    final productoId = ids.length >= 3 ? ids[2] : null;

    print(
      '🔍 Buscando mensajes entre $userId1 y $userId2, producto: $productoId',
    );

    var query = _client
        .from('mensajes')
        .select(
          'id, remitente_id, destinatario_id, producto_id, contenido, fecha_creacion',
        )
        .or(
          'and(remitente_id.eq.$userId1,destinatario_id.eq.$userId2),and(remitente_id.eq.$userId2,destinatario_id.eq.$userId1)',
        )
        .eq('eliminado', false);

    // Solo filtrar por producto si está especificado
    if (productoId != null) {
      query = query.eq('producto_id', productoId);
    }

    // Limitar si se requiere
    final resp = limit > 0
        ? await query
              .order('fecha_creacion', ascending: true)
              .limit(limit)
              .execute()
        : await query.order('fecha_creacion', ascending: true).execute();
    final data = resp.data as List<dynamic>?;

    print('🔍 Mensajes encontrados: ${data?.length ?? 0}');

    if (data == null) return [];
    return data
        .map((e) => Mensaje.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Mensaje> sendMensaje({
    required String chatId,
    required String remitenteId,
    required String contenido,
    String? productoId,
  }) async {
    print(
      '📤 sendMensaje - chatId: $chatId, remitenteId: $remitenteId',
    ); // Debug
    // chatId es "userId1_userId2_productoId" (separado por guion bajo)
    final ids = chatId.split('_');
    print('📤 IDs separados: $ids (length: ${ids.length})'); // Debug

    if (ids.length < 2) {
      throw Exception('Chat ID inválido');
    }

    // El destinatario es el que NO es el remitente (primeras 2 partes)
    final destinatarioId = ids[0] == remitenteId ? ids[1] : ids[0];
    print('📤 Destinatario: $destinatarioId'); // Debug

    // Obtener productoId del chatId si no se proporcionó
    final finalProductoId = productoId ?? (ids.length >= 3 ? ids[2] : null);

    // Validar que siempre haya un producto_id
    if (finalProductoId == null) {
      throw Exception('No se puede enviar mensaje sin un producto asociado');
    }

    final payload = {
      'remitente_id': remitenteId,
      'destinatario_id': destinatarioId,
      'producto_id': finalProductoId, // Siempre requerido
      'contenido': contenido,
      'fecha_creacion': DateTime.now().toIso8601String(),
      'eliminado': false,
      'leido': false,
    };

    final resp = await _client
        .from('mensajes')
        .insert(payload)
        .select()
        .single()
        .execute();
    final data = resp.data as Map<String, dynamic>;
    return Mensaje.fromJson(data);
  }

  RealtimeChannel subscribeChatMensajes({
    required String chatId,
    required void Function(Mensaje m) onInsert,
  }) {
    // Extraer los user IDs y opcionalmente el productoId del chatId
    // Formato nuevo: userId1_userId2_productoId (3 partes)
    // Formato antiguo: userId1_userId2 (2 partes) - para compatibilidad
    final ids = chatId.split('_');
    if (ids.length < 2) {
      throw Exception('ChatId inválido para suscripción');
    }

    final userId1 = ids[0];
    final userId2 = ids[1];
    final productoId = ids.length >= 3 ? ids[2] : null;

    final channel = _client.channel('chat:$chatId');

    // Escuchar inserciones en mensajes donde los participantes sean userId1 y userId2
    channel.on(
      RealtimeListenTypes.postgresChanges,
      ChannelFilter(event: 'INSERT', schema: 'public', table: 'mensajes'),
      (payload, [ref]) {
        final row = payload['new'] as Map<String, dynamic>?;
        if (row != null) {
          final remitenteId = row['remitente_id'] as String?;
          final destinatarioId = row['destinatario_id'] as String?;
          final msgProductoId = row['producto_id'] as String?;

          // Verificar que el mensaje es entre estos dos usuarios
          final isCorrectUsers =
              (remitenteId == userId1 && destinatarioId == userId2) ||
              (remitenteId == userId2 && destinatarioId == userId1);

          // Si hay productoId específico, también verificar que coincida
          final isCorrectProduct =
              productoId == null || msgProductoId == productoId;

          if (isCorrectUsers && isCorrectProduct) {
            onInsert(Mensaje.fromJson(row));
          }
        }
      },
    );
    channel.subscribe();
    return channel;
  }

  Future<void> unsubscribe(RealtimeChannel channel) async {
    await _client.removeChannel(channel);
  }
}
