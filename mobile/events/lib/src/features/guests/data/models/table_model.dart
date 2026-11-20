import '../../../../core/database/app_database.dart';

class TableModel {
  final int id;
  final int eventId;
  final String tableNumber;
  final String name;
  final String shape; // round, rect
  final String zone;
  final double? posX;
  final double? posY;
  final int capacity;
  final int seatedCount;
  final bool isFull;

  const TableModel({
    required this.id,
    required this.eventId,
    required this.tableNumber,
    this.name = '',
    this.shape = 'round',
    this.zone = '',
    this.posX,
    this.posY,
    required this.capacity,
    this.seatedCount = 0,
    this.isFull = false,
  });

  String get displayName => name.isNotEmpty ? name : 'Table $tableNumber';

  double get occupancyRatio =>
      capacity > 0 ? (seatedCount / capacity).clamp(0.0, 1.0) : 0.0;

  int get availableSeats => (capacity - seatedCount).clamp(0, capacity);

  TableModel copyWith({
    int? id,
    int? eventId,
    String? tableNumber,
    String? name,
    String? shape,
    String? zone,
    double? posX,
    double? posY,
    int? capacity,
    int? seatedCount,
    bool? isFull,
  }) {
    return TableModel(
      id: id ?? this.id,
      eventId: eventId ?? this.eventId,
      tableNumber: tableNumber ?? this.tableNumber,
      name: name ?? this.name,
      shape: shape ?? this.shape,
      zone: zone ?? this.zone,
      posX: posX ?? this.posX,
      posY: posY ?? this.posY,
      capacity: capacity ?? this.capacity,
      seatedCount: seatedCount ?? this.seatedCount,
      isFull: isFull ?? this.isFull,
    );
  }

  factory TableModel.fromJson(Map<String, dynamic> json) {
    final cap = json['capacity'] as int? ?? 8;
    final seated = json['seated_count'] as int? ?? 0;
    return TableModel(
      id: json['id'] as int? ?? 0,
      eventId: json['event'] as int? ?? 0,
      tableNumber: json['table_number']?.toString() ?? '',
      name: json['name'] as String? ?? '',
      shape: json['shape'] as String? ?? 'round',
      zone: json['zone'] as String? ?? '',
      posX: (json['pos_x'] as num?)?.toDouble(),
      posY: (json['pos_y'] as num?)?.toDouble(),
      capacity: cap,
      seatedCount: seated,
      isFull: (json['is_full'] as bool?) ?? (seated >= cap),
    );
  }

  factory TableModel.fromLocal(LocalTable local) {
    return TableModel(
      id: local.id,
      eventId: local.eventId,
      tableNumber: local.tableNumber,
      name: '',
      shape: 'round',
      zone: '',
      capacity: local.capacity,
      seatedCount: local.seatedCount,
      isFull: local.seatedCount >= local.capacity,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'event': eventId,
        'table_number': tableNumber,
        'name': name,
        'shape': shape,
        'zone': zone,
        if (posX != null) 'pos_x': posX,
        if (posY != null) 'pos_y': posY,
        'capacity': capacity,
        'seated_count': seatedCount,
        'is_full': isFull,
      };
}
