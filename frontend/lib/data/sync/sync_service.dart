import '../local/local_database.dart';
import '../remote/api_client.dart';
import '../../domain/models/product.dart';

class SyncService {
  SyncService(
      {required LocalDatabase localDatabase, required ApiClient apiClient})
      : _localDatabase = localDatabase,
        _apiClient = apiClient;

  final LocalDatabase _localDatabase;
  final ApiClient _apiClient;

  Future<void> syncNow() async {
    final storeId = await _localDatabase.getStoreId();
    if (storeId == null || storeId.isEmpty) {
      throw Exception('No se encontró el ID de la tienda. Inicia sesión o configura la tienda antes de sincronizar.');
    }

    final store = await _localDatabase.getStore(storeId);
    if (store != null) {
      try {
        await _apiClient.syncStore(store);
      } catch (_) {
        // Si falla la sincronización de la tienda, continuamos con el resto
      }
    }

    final pendingProducts = await _localDatabase.productsPendingSync();
    await _apiClient.pushProducts(pendingProducts, storeId: storeId);
    await _localDatabase.markProductsSynced(
      pendingProducts.map((e) => e.productId).toList(),
    );

    final pendingProformas = await _localDatabase.proformasPendingSync();
    await _apiClient.pushProformas(pendingProformas, storeId: storeId);
    await _localDatabase.markProformasSynced(
      pendingProformas.map((e) => e.proformaId).toList(),
    );

    final lastSync = await _localDatabase.getMeta('last_sync');
    final remoteProducts = await _apiClient.pullProducts(lastSync, storeId: storeId);
    for (final product in remoteProducts) {
      final syncedProduct = Product(
        productId: product.productId,
        name: product.name,
        category: product.category,
        barcode: product.barcode,
        unit: product.unit,
        price: product.price,
        stock: product.stock,
        imageUrl: product.imageUrl,
        imagePublicId: product.imagePublicId,
        imageLocalPath: product.imageLocalPath,
        deleted: product.deleted,
        updatedAtClient: product.updatedAtClient,
        needsSync: 0,
      );
      await _localDatabase.upsertProduct(syncedProduct);
    }

    final remoteProformas = await _apiClient.pullProformas(lastSync, storeId: storeId);
    for (final proforma in remoteProformas) {
      await _localDatabase.saveProforma(
        proforma.copyWith(needsSync: 0),
      );
    }

    await _localDatabase.setMeta(
        'last_sync', DateTime.now().toUtc().toIso8601String());
  }
}
