import 'dart:async';
import '../data/local/local_database.dart';
import '../data/remote/api_client.dart';
import '../domain/models/product.dart';

enum SyncConflictStrategy { keepLocal, keepRemote, merge }

class ImprovedSyncService {
  final LocalDatabase _localDatabase;
  final ApiClient _apiClient;
  int _maxRetries;
  Duration _retryDelay;

  ImprovedSyncService({
    required LocalDatabase localDatabase,
    required ApiClient apiClient,
    int maxRetries = 3,
    Duration retryDelay = const Duration(seconds: 2),
  })  : _localDatabase = localDatabase,
        _apiClient = apiClient,
        _maxRetries = maxRetries,
        _retryDelay = retryDelay;

  /// Execute sync with retry logic and conflict handling
  Future<SyncResult> syncWithRetry({
    SyncConflictStrategy conflictStrategy = SyncConflictStrategy.merge,
  }) async {
    int attempt = 0;
    SyncResult? lastError;

    while (attempt < _maxRetries) {
      try {
        return await _performSync(conflictStrategy: conflictStrategy);
      } catch (e) {
        attempt++;
        lastError = SyncResult(
          success: false,
          error: 'Attempt $attempt failed: $e',
          itemsSynced: 0,
          conflictsResolved: 0,
          retryCount: attempt,
        );

        if (attempt < _maxRetries) {
          // Exponential backoff
          await Future.delayed(_retryDelay * attempt);
        }
      }
    }

    return lastError ??
        SyncResult(
          success: false,
          error: 'Max retries reached',
          itemsSynced: 0,
          conflictsResolved: 0,
          retryCount: _maxRetries,
        );
  }

  Future<SyncResult> _performSync({
    required SyncConflictStrategy conflictStrategy,
  }) async {
    int itemsSynced = 0;
    int conflictsResolved = 0;

    final storeId = await _localDatabase.getStoreId();
    if (storeId == null || storeId.isEmpty) {
      throw Exception('No se encontró el ID de la tienda. Inicia sesión o configura la tienda antes de sincronizar.');
    }

    // Sync store first
    try {
      final store = await _localDatabase.getStore(storeId);
      if (store != null) {
        await _apiClient.syncStore(store);
      }
    } catch (e) {
      throw Exception('Failed to sync store: $e');
    }

    // Sync products
    try {
      final pendingProducts = await _localDatabase.productsPendingSync();
      if (pendingProducts.isNotEmpty) {
        await _apiClient.pushProducts(pendingProducts, storeId: storeId);
        await _localDatabase.markProductsSynced(
          pendingProducts.map((e) => e.productId).toList(),
        );
        itemsSynced += pendingProducts.length;
      }
    } catch (e) {
      throw Exception('Failed to sync products: $e');
    }

    // Sync proformas
    try {
      final pendingProformas = await _localDatabase.proformasPendingSync();
      if (pendingProformas.isNotEmpty) {
        await _apiClient.pushProformas(pendingProformas, storeId: storeId);
        await _localDatabase.markProformasSynced(
          pendingProformas.map((e) => e.proformaId).toList(),
        );
        itemsSynced += pendingProformas.length;
      }
    } catch (e) {
      throw Exception('Failed to sync proformas: $e');
    }

    // Pull remote changes
    try {
      final lastSync = await _localDatabase.getMeta('last_sync');
      final remoteProducts = await _apiClient.pullProducts(lastSync, storeId: storeId);

      for (final product in remoteProducts) {
        // Check for conflicts
        final localProduct = await _localDatabase.getProduct(product.productId);

        if (localProduct != null) {
          // Conflict exists
          final resolvedProduct = _resolveConflict(
            local: localProduct,
            remote: product,
            strategy: conflictStrategy,
          );
          await _localDatabase.upsertProduct(
            resolvedProduct.copyWith(needsSync: 0),
          );
          conflictsResolved++;
        } else {
          // No conflict, just upsert
          await _localDatabase.upsertProduct(
            product.copyWith(needsSync: 0),
          );
        }
      }

      final remoteProformas = await _apiClient.pullProformas(lastSync, storeId: storeId);
      for (final proforma in remoteProformas) {
        await _localDatabase.saveProforma(
          proforma.copyWith(needsSync: 0),
        );
      }
    } catch (e) {
      throw Exception('Failed to pull remote changes: $e');
    }

    // Update last sync timestamp
    await _localDatabase.setMeta(
      'last_sync',
      DateTime.now().toUtc().toIso8601String(),
    );

    return SyncResult(
      success: true,
      error: null,
      itemsSynced: itemsSynced,
      conflictsResolved: conflictsResolved,
      retryCount: 0,
    );
  }

  /// Resolve conflicts between local and remote versions
  Product _resolveConflict({
    required Product local,
    required Product remote,
    required SyncConflictStrategy strategy,
  }) {
    switch (strategy) {
      case SyncConflictStrategy.keepLocal:
        return local;
      case SyncConflictStrategy.keepRemote:
        return remote;
      case SyncConflictStrategy.merge:
        // Merge strategy: prefer remote but keep local stock if it's higher
        return remote.copyWith(
          stock: local.stock > remote.stock ? local.stock : remote.stock,
        );
    }
  }

  /// Set max retries and retry delay
  void setRetryPolicy({int maxRetries = 3, Duration retryDelay = const Duration(seconds: 2)}) {
    _maxRetries = maxRetries;
    _retryDelay = retryDelay;
  }
}

class SyncResult {
  final bool success;
  final String? error;
  final int itemsSynced;
  final int conflictsResolved;
  final int retryCount;

  SyncResult({
    required this.success,
    this.error,
    required this.itemsSynced,
    required this.conflictsResolved,
    required this.retryCount,
  });

  @override
  String toString() => 'SyncResult(success: $success, items: $itemsSynced, '
      'conflicts: $conflictsResolved, retries: $retryCount)';
}
