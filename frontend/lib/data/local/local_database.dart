import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/staff_user.dart';
import '../../domain/models/product.dart';
import '../../domain/models/proforma.dart';
import '../../domain/models/store.dart';

class LocalDatabase {
  LocalDatabase._();

  static final LocalDatabase instance = LocalDatabase._();

  Database? _db;

  Future<Database> get db async {
    if (_db != null) {
      return _db!;
    }

    final path = join(await getDatabasesPath(), 'tiendala.db');
    _db = await openDatabase(
      path,
      version: 5,
      onCreate: (database, version) async {
        await database.execute('''
          CREATE TABLE products (
            product_id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            category TEXT NOT NULL DEFAULT 'General',
            barcode TEXT,
            unit TEXT,
            price REAL NOT NULL,
            stock REAL NOT NULL,
            image_url TEXT NOT NULL DEFAULT '',
            image_public_id TEXT NOT NULL DEFAULT '',
            image_local_path TEXT NOT NULL DEFAULT '',
            deleted INTEGER NOT NULL DEFAULT 0,
            updated_at_client TEXT NOT NULL,
            needs_sync INTEGER NOT NULL DEFAULT 1
          )
        ''');

        await database.execute('''
          CREATE TABLE proformas (
            proforma_id TEXT PRIMARY KEY,
            customer_name TEXT,
            note TEXT,
            total REAL NOT NULL,
            deleted INTEGER NOT NULL DEFAULT 0,
            updated_at_client TEXT NOT NULL,
            needs_sync INTEGER NOT NULL DEFAULT 1
          )
        ''');

        await database.execute('''
          CREATE TABLE proforma_items (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            proforma_id TEXT NOT NULL,
            product_id TEXT NOT NULL,
            name TEXT NOT NULL,
            qty INTEGER NOT NULL,
            price REAL NOT NULL,
            FOREIGN KEY (proforma_id) REFERENCES proformas(proforma_id)
          )
        ''');

        await database.execute('''
          CREATE TABLE app_meta (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )
        ''');

        await database.execute('''
          CREATE TABLE staff_users (
            user_id TEXT PRIMARY KEY,
            username TEXT NOT NULL UNIQUE,
            display_name TEXT NOT NULL,
            role TEXT NOT NULL,
            pin_hash TEXT NOT NULL,
            pin_salt TEXT NOT NULL,
            active INTEGER NOT NULL DEFAULT 1,
            created_at TEXT NOT NULL
          )
        ''');

        await database.execute('''
          CREATE TABLE stores (
            store_id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            address TEXT NOT NULL DEFAULT '',
            currency_locale TEXT NOT NULL DEFAULT 'es_PE',
            currency_symbol TEXT NOT NULL DEFAULT 'S/',
            created_at TEXT NOT NULL
          )
        ''');
      },
      onUpgrade: (database, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _addColumnIfMissing(
              database, 'products', 'image_url', "TEXT NOT NULL DEFAULT ''");
          await _addColumnIfMissing(database, 'products', 'image_public_id',
              "TEXT NOT NULL DEFAULT ''");
          await _addColumnIfMissing(database, 'products', 'image_local_path',
              "TEXT NOT NULL DEFAULT ''");
        }
        if (oldVersion < 3) {
          await _addColumnIfMissing(database, 'products', 'category',
              "TEXT NOT NULL DEFAULT 'General'");
        }
        if (oldVersion < 4) {
          await database.execute('''
            CREATE TABLE IF NOT EXISTS staff_users (
              user_id TEXT PRIMARY KEY,
              username TEXT NOT NULL UNIQUE,
              display_name TEXT NOT NULL,
              role TEXT NOT NULL,
              pin_hash TEXT NOT NULL,
              pin_salt TEXT NOT NULL,
              active INTEGER NOT NULL DEFAULT 1,
              created_at TEXT NOT NULL
            )
          ''');
        }
        if (oldVersion < 5) {
          await database.execute('''
            CREATE TABLE IF NOT EXISTS stores (
              store_id TEXT PRIMARY KEY,
              name TEXT NOT NULL,
              address TEXT NOT NULL DEFAULT '',
              currency_locale TEXT NOT NULL DEFAULT 'es_PE',
              currency_symbol TEXT NOT NULL DEFAULT 'S/',
              created_at TEXT NOT NULL
            )
          ''');
        }
      },
    );

    return _db!;
  }

  Future<void> _addColumnIfMissing(
    Database database,
    String table,
    String column,
    String type,
  ) async {
    final info = await database.rawQuery('PRAGMA table_info($table)');
    final exists = info.any((row) => row['name'] == column);
    if (!exists) {
      await database.execute('ALTER TABLE $table ADD COLUMN $column $type');
    }
  }

  Future<List<Product>> allProducts() async {
    final database = await db;
    final rows = await database.query(
      'products',
      where: 'deleted = 0',
      orderBy: 'name ASC',
    );
    return rows.map(Product.fromMap).toList();
  }

  Future<void> upsertProduct(Product product) async {
    final database = await db;
    await database.insert(
      'products',
      product.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Product>> productsPendingSync() async {
    final database = await db;
    final rows = await database.query('products', where: 'needs_sync = 1');
    return rows.map(Product.fromMap).toList();
  }

  Future<void> markProductsSynced(List<String> ids) async {
    if (ids.isEmpty) {
      return;
    }
    final database = await db;
    final placeholders = List.filled(ids.length, '?').join(',');
    await database.rawUpdate(
      'UPDATE products SET needs_sync = 0 WHERE product_id IN ($placeholders)',
      ids,
    );
  }

  Future<void> saveProforma(Proforma proforma) async {
    final database = await db;
    await database.transaction((txn) async {
      await txn.insert(
        'proformas',
        {
          'proforma_id': proforma.proformaId,
          'customer_name': proforma.customerName,
          'note': proforma.note,
          'total': proforma.total,
          'deleted': proforma.deleted ? 1 : 0,
          'updated_at_client': proforma.updatedAtClient,
          'needs_sync': proforma.needsSync,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );

      await txn.delete(
        'proforma_items',
        where: 'proforma_id = ?',
        whereArgs: [proforma.proformaId],
      );

      for (final item in proforma.items) {
        await txn.insert(
          'proforma_items',
          {
            'proforma_id': proforma.proformaId,
            'product_id': item.productId,
            'name': item.name,
            'qty': item.qty,
            'price': item.price,
          },
        );
      }
    });
  }

  Future<List<Proforma>> proformasPendingSync() async {
    final database = await db;
    final rows = await database.query('proformas', where: 'needs_sync = 1');
    final List<Proforma> proformas = [];

    for (final row in rows) {
      final itemsRows = await database.query(
        'proforma_items',
        where: 'proforma_id = ?',
        whereArgs: [row['proforma_id']],
      );

      final items = itemsRows
          .map(
            (item) => ProformaItem(
              productId: item['product_id'] as String,
              name: item['name'] as String,
              qty: item['qty'] as int,
              price: (item['price'] as num).toDouble(),
            ),
          )
          .toList();

      proformas.add(
        Proforma(
          proformaId: row['proforma_id'] as String,
          customerName: (row['customer_name'] as String?) ?? '',
          note: (row['note'] as String?) ?? '',
          items: items,
          total: (row['total'] as num).toDouble(),
          deleted: (row['deleted'] as int? ?? 0) == 1,
          updatedAtClient: row['updated_at_client'] as String,
          needsSync: row['needs_sync'] as int? ?? 0,
        ),
      );
    }

    return proformas;
  }

  Future<void> markProformasSynced(List<String> ids) async {
    if (ids.isEmpty) {
      return;
    }
    final database = await db;
    final placeholders = List.filled(ids.length, '?').join(',');
    await database.rawUpdate(
      'UPDATE proformas SET needs_sync = 0 WHERE proforma_id IN ($placeholders)',
      ids,
    );
  }

  Future<void> setMeta(String key, String value) async {
    final database = await db;
    await database.insert(
      'app_meta',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<String?> getMeta(String key) async {
    final database = await db;
    final rows =
        await database.query('app_meta', where: 'key = ?', whereArgs: [key]);
    if (rows.isEmpty) {
      return null;
    }
    return rows.first['value'] as String;
  }

  Future<bool> hasAnyStaffUser() async {
    final database = await db;
    final rows = await database.rawQuery(
      'SELECT COUNT(*) AS total FROM staff_users WHERE active = 1',
    );
    return (rows.first['total'] as int? ?? 0) > 0;
  }

  Future<bool> ownerExists() async {
    final database = await db;
    final rows = await database.rawQuery(
      "SELECT COUNT(*) AS total FROM staff_users WHERE role = 'owner' AND active = 1",
    );
    return (rows.first['total'] as int? ?? 0) > 0;
  }

  Future<void> createStaffUser({
    required String userId,
    required String username,
    required String displayName,
    required String role,
    required String pinHash,
    required String pinSalt,
  }) async {
    final database = await db;
    await database.insert(
      'staff_users',
      {
        'user_id': userId,
        'username': username,
        'display_name': displayName,
        'role': role,
        'pin_hash': pinHash,
        'pin_salt': pinSalt,
        'active': 1,
        'created_at': DateTime.now().toUtc().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<Map<String, Object?>?> getStaffAuthRecord(String username) async {
    final database = await db;
    final rows = await database.query(
      'staff_users',
      where: 'username = ? AND active = 1',
      whereArgs: [username],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return rows.first;
  }

  Future<List<StaffUser>> listWorkers() async {
    final database = await db;
    final rows = await database.query(
      'staff_users',
      where: "role = 'worker' AND active = 1",
      orderBy: 'display_name ASC',
    );
    return rows.map(StaffUser.fromMap).toList();
  }

  Future<void> deactivateWorker(String userId) async {
    final database = await db;
    await database.update(
      'staff_users',
      {'active': 0},
      where: "user_id = ? AND role = 'worker'",
      whereArgs: [userId],
    );
  }

  // Store methods

  Future<void> upsertStore(Store store) async {
    final database = await db;
    await database.insert(
      'stores',
      store.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Store?> getStore(String storeId) async {
    final database = await db;
    final rows = await database.query(
      'stores',
      where: 'store_id = ?',
      whereArgs: [storeId],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return Store.fromMap(rows.first);
  }

  Future<String?> getStoreId() async {
    return getMeta('store_id');
  }

  Future<String> getOrCreateStoreId(String storeName, {String? existingStoreId}) async {
    final existing = await getMeta('store_id');
    if (existing != null && existing.isNotEmpty) {
      return existing;
    }

    final storeId = existingStoreId ?? const Uuid().v4();
    final now = DateTime.now().toUtc().toIso8601String();

    final store = Store(
      storeId: storeId,
      name: storeName,
      createdAt: now,
    );

    await upsertStore(store);
    await setMeta('store_id', storeId);

    return storeId;
  }

  Future<bool> hasStore() async {
    final storeId = await getMeta('store_id');
    return storeId != null && storeId.isNotEmpty;
  }

  // New methods for backup, analytics, and localization services

  Future<List<Product>> getAllProducts() async {
    return allProducts();
  }

  Future<Product?> getProduct(String productId) async {
    final database = await db;
    final rows = await database.query(
      'products',
      where: 'product_id = ? AND deleted = 0',
      whereArgs: [productId],
      limit: 1,
    );
    if (rows.isEmpty) {
      return null;
    }
    return Product.fromMap(rows.first);
  }

  Future<List<Proforma>> getAllProformas() async {
    final database = await db;
    final rows = await database.query(
      'proformas',
      where: 'deleted = 0',
      orderBy: 'updated_at_client DESC',
    );
    final List<Proforma> proformas = [];

    for (final row in rows) {
      final itemsRows = await database.query(
        'proforma_items',
        where: 'proforma_id = ?',
        whereArgs: [row['proforma_id']],
      );

      final items = itemsRows
          .map(
            (item) => ProformaItem(
              productId: item['product_id'] as String,
              name: item['name'] as String,
              qty: item['qty'] as int,
              price: (item['price'] as num).toDouble(),
            ),
          )
          .toList();

      proformas.add(
        Proforma(
          proformaId: row['proforma_id'] as String,
          customerName: (row['customer_name'] as String?) ?? '',
          note: (row['note'] as String?) ?? '',
          items: items,
          total: (row['total'] as num).toDouble(),
          deleted: (row['deleted'] as int? ?? 0) == 1,
          updatedAtClient: row['updated_at_client'] as String,
          needsSync: row['needs_sync'] as int? ?? 0,
        ),
      );
    }

    return proformas;
  }

  Future<Map<String, String>> getAllMeta() async {
    final database = await db;
    final rows = await database.query('app_meta');
    final result = <String, String>{};
    for (final row in rows) {
      result[row['key'] as String] = row['value'] as String;
    }
    return result;
  }
}
