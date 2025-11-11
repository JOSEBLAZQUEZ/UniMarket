import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../services/notification_service.dart';

class ChatItem {
  final String id; // ID del otro usuario
  final String name;
  String lastMessage;
  String when; // simple display like '10:30 AM' or 'Ayer'
  int unread;

  ChatItem({
    required this.id,
    required this.name,
    required this.lastMessage,
    required this.when,
    this.unread = 0,
  });
}

class ChatProvider extends ChangeNotifier {
  final _supabase = Supabase.instance.client;
  final List<ChatItem> _chats = [];
  RealtimeChannel? _realtimeChannel;
  bool _isRealtimeInitialized = false;

  String? _openChatId; // chat actualmente abierto
  bool _isLoading = false;

  List<ChatItem> get chats => List.unmodifiable(_chats);
  int get totalUnread => _chats.fold(0, (sum, c) => sum + c.unread);
  String? get openChatId => _openChatId;
  bool get isLoading => _isLoading;

  // Cargar conversaciones del usuario actual
  Future<void> loadChats() async {
    print('🔄 ChatProvider: Iniciando loadChats()');
    _isLoading = true;
    notifyListeners();

    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) {
        print('⚠️ ChatProvider: No hay usuario autenticado');
        return;
      }

      print('👤 ChatProvider: Cargando chats para usuario: $userId');

      // Obtener mensajes donde el usuario participa, agrupados por conversación
      final response = await _supabase
          .from('mensajes')
          .select(
            'remitente_id, destinatario_id, producto_id, contenido, fecha_creacion',
          )
          .or('remitente_id.eq.$userId,destinatario_id.eq.$userId')
          .order('fecha_creacion', ascending: false)
          .limit(100);

      _chats.clear();

      // Agrupar por conversación única (userId1_userId2_productoId)
      final Map<String, Map<String, dynamic>> conversaciones = {};

      for (var msg in response as List) {
        final remitenteId = msg['remitente_id'] as String;
        final destinatarioId = msg['destinatario_id'] as String;
        final productoId = msg['producto_id'] as String?; // Puede ser null

        // Determinar el otro usuario
        final otroUsuarioId = remitenteId == userId
            ? destinatarioId
            : remitenteId;

        // Crear chatId en formato: userId1_userId2_productoId (ordenados)
        // Si no hay producto, usar formato antiguo: userId1_userId2
        final ids = [userId, otroUsuarioId]..sort();
        final chatId = productoId != null
            ? '${ids[0]}_${ids[1]}_$productoId'
            : '${ids[0]}_${ids[1]}';

        // Solo tomar el mensaje más reciente de cada conversación
        if (!conversaciones.containsKey(chatId)) {
          conversaciones[chatId] = {
            'otroUsuarioId': otroUsuarioId,
            'productoId': productoId,
            'ultimoMensaje': msg['contenido'],
            'ultimaFecha': msg['fecha_creacion'],
          };
        }
      }

      // Crear ChatItems desde las conversaciones
      for (var entry in conversaciones.entries) {
        final chatId = entry.key;
        final data = entry.value;

        // Obtener nombre del otro usuario
        final perfilResp = await _supabase
            .from('perfiles')
            .select('nombre')
            .eq('id', data['otroUsuarioId'])
            .maybeSingle();

        final nombre = perfilResp?['nombre'] ?? 'Usuario';

        // Obtener nombre del producto si existe
        String displayName = nombre;
        if (data['productoId'] != null) {
          final productoResp = await _supabase
              .from('productos')
              .select('nombre')
              .eq('id', data['productoId'])
              .maybeSingle();

          final productoNombre = productoResp?['nombre'] ?? 'Producto';
          displayName = '$nombre - $productoNombre';
        }

        _chats.add(
          ChatItem(
            id: chatId, // userId1_userId2_productoId o userId1_userId2
            name: displayName, // Mostrar usuario y producto (si existe)
            lastMessage: data['ultimoMensaje'] ?? 'Sin mensajes',
            when: _formatTime(data['ultimaFecha']),
            unread: 0, // TODO: implementar conteo de no leídos
          ),
        );
      }
    } catch (e) {
      print('❌ Error cargando chats: $e');
    } finally {
      _isLoading = false;
      notifyListeners();

      // Inicializar Realtime solo la primera vez
      if (!_isRealtimeInitialized) {
        print('🔔 ChatProvider: Inicializando Realtime por primera vez');
        _subscribeToRealtimeMessages();
        _isRealtimeInitialized = true;
      }
    }
  }

  // Suscribirse a mensajes nuevos en tiempo real
  void _subscribeToRealtimeMessages() {
    final userId = _supabase.auth.currentUser?.id;
    if (userId == null) {
      print('⚠️ ChatProvider: No se puede suscribir, usuario no autenticado');
      return;
    }

    print('🔔 ChatProvider: Suscribiendo a mensajes en tiempo real');

    // Cancelar suscripción anterior si existe
    _realtimeChannel?.unsubscribe();

    // Crear nueva suscripción
    _realtimeChannel = _supabase.channel('chat_list_updates');

    _realtimeChannel!.on(
      RealtimeListenTypes.postgresChanges,
      ChannelFilter(event: 'INSERT', schema: 'public', table: 'mensajes'),
      (payload, [ref]) async {
        print('📨 ChatProvider: Mensaje nuevo recibido en realtime!');
        final row = payload['new'] as Map<String, dynamic>?;
        if (row == null) {
          print('⚠️ ChatProvider: Payload vacío');
          return;
        }

        final remitenteId = row['remitente_id'] as String?;
        final destinatarioId = row['destinatario_id'] as String?;
        final productoId = row['producto_id'] as String?;
        final contenido = row['contenido'] as String?;
        final fechaCreacion = row['fecha_creacion'] as String?;

        print(
          '📨 Remitente: $remitenteId, Destinatario: $destinatarioId, Contenido: $contenido',
        );

        // Solo procesar si el usuario actual está involucrado
        if (remitenteId != userId && destinatarioId != userId) {
          print('⚠️ Mensaje no es para este usuario');
          return;
        }

        // Determinar el otro usuario
        final otroUsuarioId = remitenteId == userId
            ? destinatarioId
            : remitenteId;
        if (otroUsuarioId == null) return;

        // Crear chatId PRIMERO
        final ids = [userId, otroUsuarioId]..sort();
        final chatId = productoId != null
            ? '${ids[0]}_${ids[1]}_$productoId'
            : '${ids[0]}_${ids[1]}';

        // Mostrar notificación solo si:
        // 1. El mensaje es para mí (destinatario)
        // 2. No es mi propio mensaje
        // 3. NO estoy viendo ese chat específico
        final isMessageForMe = destinatarioId == userId;
        if (isMessageForMe && remitenteId != userId && _openChatId != chatId) {
          print(
            '📬 Mostrando notificación de mensaje nuevo (chat: $chatId, abierto: $_openChatId)',
          );

          // Obtener nombre del remitente
          String nombreRemitente = 'Nuevo mensaje';
          try {
            final perfilResp = await _supabase
                .from('perfiles')
                .select('nombre')
                .eq('id', remitenteId)
                .maybeSingle();
            nombreRemitente = perfilResp?['nombre'] ?? 'Usuario';
          } catch (e) {
            print('⚠️ Error obteniendo nombre: $e');
          }

          // Mostrar notificación
          await NotificationService().showLocalNotification(
            title: nombreRemitente,
            body: contenido ?? '',
          );
        } else if (_openChatId == chatId) {
          print('🔕 No mostrar notificación: estás en ese chat');
        }

        // Buscar el chat en la lista
        final idx = _chats.indexWhere((c) => c.id == chatId);

        if (idx != -1) {
          // Actualizar chat existente
          _chats[idx].lastMessage = contenido ?? '';
          _chats[idx].when = _formatTime(fechaCreacion);

          // Incrementar unread solo si no es el chat abierto y el mensaje no es del usuario actual
          if (_openChatId != chatId && remitenteId != userId) {
            _chats[idx].unread += 1;
          }

          // Mover el chat al inicio de la lista
          final chat = _chats.removeAt(idx);
          _chats.insert(0, chat);

          notifyListeners();
        } else {
          // Nuevo chat - recargar toda la lista solo si ya está cargada
          if (_chats.isNotEmpty) {
            await loadChats();
          }
        }
      },
    );

    _realtimeChannel!.subscribe();
  }

  String _formatTime(String? timestamp) {
    if (timestamp == null) return '';
    try {
      final date = DateTime.parse(timestamp);
      final now = DateTime.now();
      final diff = now.difference(date);

      if (diff.inMinutes < 60) {
        return '${diff.inMinutes} min';
      } else if (diff.inHours < 24) {
        return '${diff.inHours}h';
      } else if (diff.inDays == 1) {
        return 'Ayer';
      } else if (diff.inDays < 7) {
        return '${diff.inDays}d';
      } else {
        return '${date.day}/${date.month}';
      }
    } catch (e) {
      return '';
    }
  }

  // Llamar al abrir un chat (marca como leído y setea chat abierto)
  void openChat(String chatId) {
    _openChatId = chatId;
    final idx = _chats.indexWhere((c) => c.id == chatId);
    if (idx != -1 && _chats[idx].unread > 0) {
      _chats[idx].unread = 0;
      notifyListeners();
    } else {
      notifyListeners();
    }
  }

  // Llamar al salir del chat
  void closeChat() {
    _openChatId = null;
  }

  // Eliminar un chat (elimina todos los mensajes de esa conversación)
  Future<void> deleteChat(String chatId) async {
    try {
      final userId = _supabase.auth.currentUser?.id;
      if (userId == null) return;

      // Extraer IDs del chatId
      final ids = chatId.split('_');
      if (ids.length < 2) return;

      final userId1 = ids[0];
      final userId2 = ids[1];
      final productoId = ids.length >= 3 ? ids[2] : null;

      // Construir la consulta para eliminar mensajes
      var query = _supabase
          .from('mensajes')
          .delete()
          .or(
            'and(remitente_id.eq.$userId1,destinatario_id.eq.$userId2),and(remitente_id.eq.$userId2,destinatario_id.eq.$userId1)',
          );

      // Si hay producto específico, solo eliminar mensajes de ese producto
      if (productoId != null) {
        query = query.eq('producto_id', productoId);
      }

      await query;

      // Remover de la lista local
      _chats.removeWhere((c) => c.id == chatId);
      notifyListeners();
    } catch (e) {
      print('Error eliminando chat: $e');
      rethrow;
    }
  }

  // Simular/recibir un mensaje nuevo para un chat
  Future<void> receiveMessage({
    required String chatId,
    required String fromName,
    required String text,
  }) async {
    final idx = _chats.indexWhere((c) => c.id == chatId);
    if (idx != -1) {
      _chats[idx].lastMessage = text;
      _chats[idx].when = 'Ahora';
      if (_openChatId != chatId) {
        _chats[idx].unread += 1;
        // Notificar localmente si no está abierto
        await NotificationService().showLocalNotification(
          title: fromName,
          body: text,
        );
      }
      notifyListeners();
    }
  }

  // Obtener o crear chat por nombre (para Contactar)
  ChatItem getOrCreateChatByName(String name) {
    final id = _idFromName(name);
    final idx = _chats.indexWhere((c) => c.id == id);
    if (idx != -1) return _chats[idx];
    final newChat = ChatItem(
      id: id,
      name: name,
      lastMessage: 'Nuevo chat',
      when: 'Ahora',
      unread: 0,
    );
    _chats.insert(0, newChat);
    notifyListeners();
    return newChat;
  }

  String _idFromName(String name) =>
      name.trim().toLowerCase().replaceAll(RegExp(r'\s+'), '_');

  @override
  void dispose() {
    _realtimeChannel?.unsubscribe();
    super.dispose();
  }
}
