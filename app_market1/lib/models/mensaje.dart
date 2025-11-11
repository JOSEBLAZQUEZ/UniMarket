class Mensaje {
  final String id;
  final String remitenteId;
  final String destinatarioId;
  final String? productoId;
  final String contenido;
  final DateTime fechaCreacion;

  const Mensaje({
    required this.id,
    required this.remitenteId,
    required this.destinatarioId,
    this.productoId,
    required this.contenido,
    required this.fechaCreacion,
  });

  // Generar chatId dinámicamente (IDs ordenados, separados por guion bajo)
  String get chatId {
    final ids = [remitenteId, destinatarioId]..sort();
    return '${ids[0]}_${ids[1]}';
  }

  Mensaje copyWith({
    String? id,
    String? remitenteId,
    String? destinatarioId,
    String? productoId,
    String? contenido,
    DateTime? fechaCreacion,
  }) {
    return Mensaje(
      id: id ?? this.id,
      remitenteId: remitenteId ?? this.remitenteId,
      destinatarioId: destinatarioId ?? this.destinatarioId,
      productoId: productoId ?? this.productoId,
      contenido: contenido ?? this.contenido,
      fechaCreacion: fechaCreacion ?? this.fechaCreacion,
    );
  }

  factory Mensaje.fromJson(Map<String, dynamic> json) {
    return Mensaje(
      id: (json['id'] ?? '') as String,
      remitenteId: (json['remitente_id'] ?? '') as String,
      destinatarioId: (json['destinatario_id'] ?? '') as String,
      productoId: json['producto_id'] as String?,
      contenido: (json['contenido'] ?? '') as String,
      fechaCreacion:
          DateTime.tryParse(json['fecha_creacion']?.toString() ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'remitente_id': remitenteId,
      'destinatario_id': destinatarioId,
      if (productoId != null) 'producto_id': productoId,
      'contenido': contenido,
      'fecha_creacion': fechaCreacion.toIso8601String(),
    };
  }

  @override
  String toString() {
    return 'Mensaje(id: ' +
        id +
        ', chatId: ' +
        chatId +
        ', remitenteId: ' +
        remitenteId +
        ', destinatarioId: ' +
        destinatarioId +
        ', contenido: ' +
        contenido +
        ', fechaCreacion: ' +
        fechaCreacion.toIso8601String() +
        ')';
  }
}
