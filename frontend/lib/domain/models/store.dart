class Store {
  final String storeId;
  final String name;
  final String address;
  final String currencyLocale;
  final String currencySymbol;
  final String createdAt;

  const Store({
    required this.storeId,
    required this.name,
    this.address = '',
    this.currencyLocale = 'es_PE',
    this.currencySymbol = 'S/',
    this.createdAt = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'store_id': storeId,
      'name': name,
      'address': address,
      'currency_locale': currencyLocale,
      'currency_symbol': currencySymbol,
      'created_at': createdAt,
    };
  }

  factory Store.fromMap(Map<String, dynamic> map) {
    return Store(
      storeId: map['store_id'] as String,
      name: map['name'] as String,
      address: (map['address'] as String?) ?? '',
      currencyLocale: (map['currency_locale'] as String?) ?? 'es_PE',
      currencySymbol: (map['currency_symbol'] as String?) ?? 'S/',
      createdAt: (map['created_at'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'storeId': storeId,
      'name': name,
      'address': address,
      'currencyLocale': currencyLocale,
      'currencySymbol': currencySymbol,
    };
  }

  factory Store.fromJson(Map<String, dynamic> json) {
    return Store(
      storeId: json['storeId'] as String,
      name: json['name'] as String,
      address: (json['address'] as String?) ?? '',
      currencyLocale: (json['currencyLocale'] as String?) ?? 'es_PE',
      currencySymbol: (json['currencySymbol'] as String?) ?? 'S/',
      createdAt: (json['createdAt'] as String?) ?? '',
    );
  }
}
