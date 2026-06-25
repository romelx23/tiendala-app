import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../core/config/app_env.dart';
import '../../data/local/local_database.dart';
import '../../data/remote/api_client.dart';
import '../../data/sync/sync_service.dart';
import '../../domain/models/product.dart';
import '../../domain/models/proforma.dart';

class StoreController extends ChangeNotifier {
  StoreController({
    required LocalDatabase localDatabase,
    required SyncService syncService,
    required ApiClient apiClient,
  })  : _localDatabase = localDatabase,
        _syncService = syncService,
        _apiClient = apiClient;

  final LocalDatabase _localDatabase;
  final SyncService _syncService;
  final ApiClient _apiClient;
  final Uuid _uuid = const Uuid();

  List<Product> _products = [];
  final List<ProformaItem> _proformaItems = [];

  String searchQuery = '';
  bool syncing = false;
  String? lastError;

  Timer? _syncTimer;

  List<Product> get products => _products;
  List<ProformaItem> get proformaItems => List.unmodifiable(_proformaItems);

  List<Product> get filteredProducts {
    final q = searchQuery.trim().toLowerCase();
    if (q.isEmpty) {
      return _products;
    }
    return _products
        .where(
          (p) =>
              p.name.toLowerCase().contains(q) ||
              p.barcode.toLowerCase().contains(q),
        )
        .toList();
  }

  double get proformaTotal =>
      _proformaItems.fold(0, (acc, item) => acc + item.subtotal);

  Future<void> initialize() async {
    await refreshProducts();
    _syncTimer?.cancel();
    _syncTimer = Timer.periodic(
      const Duration(seconds: AppEnv.syncIntervalSeconds),
      (_) => syncNow(),
    );
  }

  Future<void> refreshProducts() async {
    _products = await _localDatabase.allProducts();
    notifyListeners();
  }

  Future<void> addOrUpdateProduct({
    String? productId,
    required String name,
    required String category,
    required String barcode,
    required String unit,
    required double price,
    required double stock,
    String? imageLocalPath,
  }) async {
    final now = DateTime.now().toUtc().toIso8601String();
    var product = Product(
      productId: productId ?? _uuid.v4(),
      name: name,
      category: category,
      barcode: barcode,
      unit: unit,
      price: price,
      stock: stock,
      imageUrl: '',
      imagePublicId: '',
      imageLocalPath: imageLocalPath ?? '',
      deleted: false,
      updatedAtClient: now,
      needsSync: 1,
    );

    await _localDatabase.upsertProduct(product);

    if (imageLocalPath != null && imageLocalPath.isNotEmpty) {
      try {
        final uploaded = await _apiClient.uploadProductImage(
          productId: product.productId,
          imagePath: imageLocalPath,
        );
        product = product.copyWith(
          imageUrl: uploaded['imageUrl'] ?? '',
          imagePublicId: uploaded['imagePublicId'] ?? '',
          imageLocalPath: imageLocalPath,
          needsSync: 1,
          updatedAtClient: DateTime.now().toUtc().toIso8601String(),
        );
        await _localDatabase.upsertProduct(product);
      } catch (error) {
        // Si no hay internet o falla Cloudinary, se conserva la imagen local.
        lastError = error.toString();
      }
    }

    await refreshProducts();
  }

  void setSearch(String value) {
    searchQuery = value;
    notifyListeners();
  }

  void addToProforma(Product product) {
    final index =
        _proformaItems.indexWhere((e) => e.productId == product.productId);
    if (index == -1) {
      _proformaItems.add(
        ProformaItem(
          productId: product.productId,
          name: product.name,
          qty: 1,
          price: product.price,
        ),
      );
    } else {
      final current = _proformaItems[index];
      _proformaItems[index] = ProformaItem(
        productId: current.productId,
        name: current.name,
        qty: current.qty + 1,
        price: current.price,
      );
    }
    notifyListeners();
  }

  void removeFromProforma(String productId) {
    _proformaItems.removeWhere((e) => e.productId == productId);
    notifyListeners();
  }

  void updateQty(String productId, int qty) {
    if (qty <= 0) {
      removeFromProforma(productId);
      return;
    }

    final index = _proformaItems.indexWhere((e) => e.productId == productId);
    if (index == -1) {
      return;
    }

    final current = _proformaItems[index];
    _proformaItems[index] = ProformaItem(
      productId: current.productId,
      name: current.name,
      qty: qty,
      price: current.price,
    );
    notifyListeners();
  }

  Future<void> saveCurrentProforma({
    required String customerName,
    required String note,
  }) async {
    if (_proformaItems.isEmpty) {
      throw Exception('Agrega productos a la proforma');
    }

    final proforma = Proforma(
      proformaId: _uuid.v4(),
      customerName: customerName,
      note: note,
      items: List.of(_proformaItems),
      total: proformaTotal,
      deleted: false,
      updatedAtClient: DateTime.now().toUtc().toIso8601String(),
      needsSync: 1,
    );

    await _localDatabase.saveProforma(proforma);
    _proformaItems.clear();
    notifyListeners();
  }

  Future<void> syncNow() async {
    if (syncing) {
      return;
    }

    syncing = true;
    lastError = null;
    notifyListeners();

    try {
      await _syncService.syncNow();
      await refreshProducts();
    } catch (error) {
      lastError = error.toString();
    } finally {
      syncing = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    super.dispose();
  }
}
