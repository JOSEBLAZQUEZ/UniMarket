import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../providers/chat_provider.dart';
import '../../providers/auth_provider.dart';
import '../../models/mensaje.dart';
import '../../services/mensajes_service.dart';

class ChatDetailScreen extends StatefulWidget {
  final String participantName;
  final String chatId;
  final String? productoId; // ID del producto sobre el que se habla

  const ChatDetailScreen({
    super.key,
    required this.participantName,
    required this.chatId,
    this.productoId,
  });

  @override
  State<ChatDetailScreen> createState() => _ChatDetailScreenState();
}

class _ChatDetailScreenState extends State<ChatDetailScreen>
    with WidgetsBindingObserver {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final MensajesService _mensajesService = MensajesService();
  final _supabase = Supabase.instance.client;
  RealtimeChannel? _channel;

  // Mensajes de ejemplo (mock). En el futuro se conectará a Supabase Realtime.
  final List<Mensaje> _messages = <Mensaje>[];
  Map<String, dynamic>? _producto; // Datos del producto

  // Helper para obtener el ID del otro usuario del chatId
  String _getOtherUserId(String myUid) {
    print(
      '🔍 _getOtherUserId - chatId: ${widget.chatId}, myUid: $myUid',
    ); // Debug
    final ids = widget.chatId.split('_'); // Separar por guion bajo
    // Formato nuevo: userId1_userId2_productoId (3 partes)
    // Formato antiguo: userId1_userId2 (2 partes) - compatibilidad
    print('🔍 IDs extraídos: $ids (length: ${ids.length})'); // Debug
    if (ids.length < 2) {
      print('❌ ChatId inválido!'); // Debug
      return '';
    }
    // Los dos primeros elementos son los user IDs
    final otherId = ids[0] == myUid ? ids[1] : ids[0];
    print('✅ Otro usuario: $otherId'); // Debug
    return otherId;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this); // Observar estado de la app
    // Marcar como leído apenas se monta la pantalla (en el próximo frame)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ChatProvider>().openChat(widget.chatId);
      _initDataAndRealtime();
      _loadProducto();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _messageController.dispose();
    _scrollController.dispose();

    // Notificar cierre del chat
    final provider = context.read<ChatProvider>();
    provider.closeChat();

    if (_channel != null) {
      _mensajesService.unsubscribe(_channel!);
    }
    super.dispose();
  }

  Future<void> _loadProducto() async {
    if (widget.productoId == null) return;
    try {
      final resp = await _supabase
          .from('productos')
          .select('id, nombre, precio, imagenes_url')
          .eq('id', widget.productoId!)
          .maybeSingle();
      if (resp != null && mounted) {
        setState(() {
          _producto = resp;
        });
      }
    } catch (e) {
      print('Error al cargar producto: $e');
    }
  }

  Future<void> _initDataAndRealtime() async {
    try {
      final loaded = await _mensajesService.fetchMensajes(
        widget.chatId,
        limit: 100,
      );
      if (!mounted) return;
      setState(() {
        _messages
          ..clear()
          ..addAll(loaded);
      });
      _channel = _mensajesService.subscribeChatMensajes(
        chatId: widget.chatId,
        onInsert: (m) {
          if (!mounted) return;

          // Verificar si el mensaje ya existe en la lista (evitar duplicados)
          final exists = _messages.any((msg) => msg.id == m.id);
          if (exists) {
            print('⚠️ Mensaje duplicado ignorado: ${m.id}');
            return;
          }

          // NO mostrar notificaciones aquí - se manejan en ChatProvider
          // ChatProvider ya verifica _openChatId para suprimir notificaciones en el chat actual

          setState(() {
            _messages.add(m);
          });
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            _scrollController.animateTo(
              _scrollController.position.maxScrollExtent + 60,
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
            );
          });
        },
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudieron cargar mensajes: $e')),
      );
    }
  }

  void _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;
    final uid = context.read<AuthProvider>().user?.id;
    if (uid == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Debes iniciar sesión para enviar mensajes'),
        ),
      );
      return;
    }
    _messageController.clear();
    // Optimista
    setState(() {
      _messages.add(
        Mensaje(
          id: 'tmp_${DateTime.now().millisecondsSinceEpoch}',
          remitenteId: uid,
          destinatarioId: _getOtherUserId(uid),
          contenido: text,
          fechaCreacion: DateTime.now(),
        ),
      );
    });
    try {
      final inserted = await _mensajesService.sendMensaje(
        chatId: widget.chatId,
        remitenteId: uid,
        contenido: text,
        productoId: widget.productoId, // Incluir el ID del producto
      );
      if (!mounted) return;
      final idx = _messages.indexWhere((m) => m.id.startsWith('tmp_'));
      if (idx != -1) {
        setState(() {
          _messages[idx] = inserted;
        });
      }
      context.read<ChatProvider>().receiveMessage(
        chatId: widget.chatId,
        fromName: 'Chat',
        text: inserted.contenido,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('No se pudo enviar: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.participantName.isNotEmpty ? widget.participantName : 'Chat',
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // Mostrar producto si existe
            if (_producto != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  border: Border(
                    bottom: BorderSide(color: Colors.grey.shade300),
                  ),
                ),
                child: Row(
                  children: [
                    if (_producto!['imagenes_url'] != null &&
                        (_producto!['imagenes_url'] as List).isNotEmpty)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          (_producto!['imagenes_url'] as List).first,
                          width: 60,
                          height: 60,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            width: 60,
                            height: 60,
                            color: Colors.grey.shade300,
                            child: const Icon(Icons.image_not_supported),
                          ),
                        ),
                      ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _producto!['nombre'] ?? '',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '\$${_producto!['precio']}',
                            style: TextStyle(
                              color: Colors.green.shade700,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chat_bubble_outline, color: Colors.blue),
                  ],
                ),
              ),
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  final msg = _messages[index];
                  final uid = context.read<AuthProvider>().user?.id ?? 'yo';
                  final fromMe = msg.remitenteId == uid;
                  return Align(
                    alignment: fromMe
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.of(context).size.width * 0.75,
                      ),
                      decoration: BoxDecoration(
                        color: fromMe
                            ? Theme.of(
                                context,
                              ).colorScheme.primary.withOpacity(0.1)
                            : Colors.grey[200],
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(12),
                          topRight: const Radius.circular(12),
                          bottomLeft: Radius.circular(fromMe ? 12 : 4),
                          bottomRight: Radius.circular(fromMe ? 4 : 12),
                        ),
                        border: Border.all(
                          color:
                              (fromMe
                                      ? Theme.of(context).colorScheme.primary
                                      : Colors.grey[300]!)
                                  .withOpacity(0.6),
                        ),
                      ),
                      child: Text(
                        msg.contenido,
                        style: TextStyle(
                          color: fromMe
                              ? Theme.of(context).colorScheme.primary
                              : Colors.black87,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            _Composer(controller: _messageController, onSend: _sendMessage),
          ],
        ),
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onSend;

  const _Composer({required this.controller, required this.onSend});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: controller,
                decoration: const InputDecoration(
                  hintText: 'Escribe un mensaje...',
                  border: OutlineInputBorder(),
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                ),
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => onSend(),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              onPressed: onSend,
              icon: const Icon(Icons.send),
              tooltip: 'Enviar',
            ),
          ],
        ),
      ),
    );
  }
}

// Se utiliza la clase Mensaje del modelo con campos renombrados a la nueva convención
