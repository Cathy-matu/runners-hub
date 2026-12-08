/// Summary of a completed Runners Hub store order.
class OrderRecord {
  const OrderRecord({
    required this.id,
    required this.orderNumber,
    required this.itemCount,
    required this.totalKes,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String orderNumber;
  final int itemCount;
  final int totalKes;
  final String status;
  final DateTime createdAt;

  factory OrderRecord.fromJson(Map<String, dynamic> json) {
    return OrderRecord(
      id: json['id'].toString(),
      orderNumber: json['order_number'] as String,
      itemCount: (json['item_count'] as num).round(),
      totalKes: (json['total_kes'] as num).round(),
      status: (json['status'] as String?) ?? 'Confirmed',
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'order_number': orderNumber,
        'item_count': itemCount,
        'total_kes': totalKes,
        'status': status,
        'created_at': createdAt.toIso8601String(),
      };
}
