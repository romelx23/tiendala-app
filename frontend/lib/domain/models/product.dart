class Product {
  final String productId;
  final String name;
  final String category;
  final String barcode;
  final String unit;
  final double price;
  final double stock;
  final String imageUrl;
  final String imagePublicId;
  final String imageLocalPath;
  final bool deleted;
  final String updatedAtClient;
  final int needsSync;

  const Product({
    required this.productId,
    required this.name,
    required this.category,
    required this.barcode,
    required this.unit,
    required this.price,
    required this.stock,
    required this.imageUrl,
    required this.imagePublicId,
    required this.imageLocalPath,
    required this.deleted,
    required this.updatedAtClient,
    required this.needsSync,
  });

  Product copyWith({
    String? productId,
    String? name,
    String? category,
    String? barcode,
    String? unit,
    double? price,
    double? stock,
    String? imageUrl,
    String? imagePublicId,
    String? imageLocalPath,
    bool? deleted,
    String? updatedAtClient,
    int? needsSync,
  }) {
    return Product(
      productId: productId ?? this.productId,
      name: name ?? this.name,
      category: category ?? this.category,
      barcode: barcode ?? this.barcode,
      unit: unit ?? this.unit,
      price: price ?? this.price,
      stock: stock ?? this.stock,
      imageUrl: imageUrl ?? this.imageUrl,
      imagePublicId: imagePublicId ?? this.imagePublicId,
      imageLocalPath: imageLocalPath ?? this.imageLocalPath,
      deleted: deleted ?? this.deleted,
      updatedAtClient: updatedAtClient ?? this.updatedAtClient,
      needsSync: needsSync ?? this.needsSync,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'product_id': productId,
      'name': name,
      'category': category,
      'barcode': barcode,
      'unit': unit,
      'price': price,
      'stock': stock,
      'image_url': imageUrl,
      'image_public_id': imagePublicId,
      'image_local_path': imageLocalPath,
      'deleted': deleted ? 1 : 0,
      'updated_at_client': updatedAtClient,
      'needs_sync': needsSync,
    };
  }

  factory Product.fromMap(Map<String, dynamic> map) {
    return Product(
      productId: map['product_id'] as String,
      name: map['name'] as String,
      category: (map['category'] as String?) ?? 'General',
      barcode: (map['barcode'] as String?) ?? '',
      unit: (map['unit'] as String?) ?? 'unidad',
      price: (map['price'] as num).toDouble(),
      stock: (map['stock'] as num).toDouble(),
      imageUrl: (map['image_url'] as String?) ?? '',
      imagePublicId: (map['image_public_id'] as String?) ?? '',
      imageLocalPath: (map['image_local_path'] as String?) ?? '',
      deleted: (map['deleted'] as int? ?? 0) == 1,
      updatedAtClient: map['updated_at_client'] as String,
      needsSync: map['needs_sync'] as int? ?? 0,
    );
  }

  Map<String, dynamic> toApiJson({String? storeId}) {
    final data = {
      'productId': productId,
      'name': name,
      'category': category,
      'barcode': barcode,
      'unit': unit,
      'price': price,
      'stock': stock,
      'imageUrl': imageUrl,
      'imagePublicId': imagePublicId,
      'deleted': deleted,
      'updatedAtClient': updatedAtClient,
    };
    if (storeId != null) {
      data['storeId'] = storeId;
    }
    return data;
  }

  factory Product.fromApiJson(Map<String, dynamic> map) {
    return Product(
      productId: map['productId'] as String,
      name: map['name'] as String,
      category: (map['category'] as String?) ?? 'General',
      barcode: (map['barcode'] as String?) ?? '',
      unit: (map['unit'] as String?) ?? 'unidad',
      price: (map['price'] as num).toDouble(),
      stock: (map['stock'] as num).toDouble(),
      imageUrl: (map['imageUrl'] as String?) ?? '',
      imagePublicId: (map['imagePublicId'] as String?) ?? '',
      imageLocalPath: '',
      deleted: map['deleted'] as bool? ?? false,
      updatedAtClient: map['updatedAtClient'] as String,
      needsSync: 0,
    );
  }
}
