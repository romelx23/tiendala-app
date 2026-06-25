class ProformaItem {
  final String productId;
  final String name;
  final int qty;
  final double price;

  const ProformaItem({
    required this.productId,
    required this.name,
    required this.qty,
    required this.price,
  });

  double get subtotal => qty * price;

  Map<String, dynamic> toJson() {
    return {
      'productId': productId,
      'name': name,
      'qty': qty,
      'price': price,
      'subtotal': subtotal,
    };
  }

  factory ProformaItem.fromJson(Map<String, dynamic> json) {
    return ProformaItem(
      productId: json['productId'] as String,
      name: json['name'] as String,
      qty: json['qty'] as int,
      price: (json['price'] as num).toDouble(),
    );
  }
}

class Proforma {
  final String proformaId;
  final String customerName;
  final String note;
  final List<ProformaItem> items;
  final double total;
  final bool deleted;
  final String updatedAtClient;
  final int needsSync;

  const Proforma({
    required this.proformaId,
    required this.customerName,
    required this.note,
    required this.items,
    required this.total,
    required this.deleted,
    required this.updatedAtClient,
    required this.needsSync,
  });

  /// Get the date string from updatedAtClient
  String get date => updatedAtClient.split('T').first;

  Proforma copyWith({
    String? proformaId,
    String? customerName,
    String? note,
    List<ProformaItem>? items,
    double? total,
    bool? deleted,
    String? updatedAtClient,
    int? needsSync,
  }) {
    return Proforma(
      proformaId: proformaId ?? this.proformaId,
      customerName: customerName ?? this.customerName,
      note: note ?? this.note,
      items: items ?? this.items,
      total: total ?? this.total,
      deleted: deleted ?? this.deleted,
      updatedAtClient: updatedAtClient ?? this.updatedAtClient,
      needsSync: needsSync ?? this.needsSync,
    );
  }

  Map<String, dynamic> toApiJson({String? storeId}) {
    final data = {
      'proformaId': proformaId,
      'customerName': customerName,
      'note': note,
      'items': items.map((e) => e.toJson()).toList(),
      'total': total,
      'deleted': deleted,
      'updatedAtClient': updatedAtClient,
    };
    if (storeId != null) {
      data['storeId'] = storeId;
    }
    return data;
  }

  factory Proforma.fromApiJson(Map<String, dynamic> map) {
    return Proforma(
      proformaId: map['proformaId'] as String,
      customerName: (map['customerName'] as String?) ?? '',
      note: (map['note'] as String?) ?? '',
      items: ((map['items'] as List?) ?? [])
          .map((item) => ProformaItem.fromJson(item as Map<String, dynamic>))
          .toList(),
      total: (map['total'] as num).toDouble(),
      deleted: map['deleted'] as bool? ?? false,
      updatedAtClient: map['updatedAtClient'] as String,
      needsSync: 0,
    );
  }
}
