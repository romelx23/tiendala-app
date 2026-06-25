import 'dart:convert';
import 'package:http/http.dart' as http;
import '../core/config/app_env.dart';
import '../data/local/local_database.dart';

class BackupService {
  final LocalDatabase _localDatabase;
  final http.Client _httpClient;

  BackupService({
    required LocalDatabase localDatabase,
    http.Client? httpClient,
  })  : _localDatabase = localDatabase,
        _httpClient = httpClient ?? http.Client();

  static const _backupKey = 'last_backup_timestamp';

  /// Create and upload a backup to the cloud
  Future<bool> uploadBackup({required String storeName}) async {
    try {
      // Get all data from local database
      final products = await _localDatabase.getAllProducts();
      final proformas = await _localDatabase.getAllProformas();
      final metaData = await _localDatabase.getAllMeta();

      // Create backup object
      final backupData = {
        'timestamp': DateTime.now().toUtc().toIso8601String(),
        'storeName': storeName,
        'data': {
          'products': products.map((p) => p.toApiJson()).toList(),
          'proformas': proformas.map((p) => p.toApiJson()).toList(),
          'metadata': metaData,
        },
      };

      // Upload to server
      final response = await _httpClient.post(
        Uri.parse('${AppEnv.apiBaseUrl}/api/backups/upload'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(backupData),
      ).timeout(const Duration(minutes: 5));

      if (response.statusCode >= 400) {
        throw Exception('Backup failed: ${response.statusCode}');
      }

      // Save backup timestamp
      await _localDatabase.setMeta(
        _backupKey,
        DateTime.now().toUtc().toIso8601String(),
      );

      return true;
    } catch (e) {
      throw Exception('Error during backup: $e');
    }
  }

  /// Get the timestamp of the last successful backup
  Future<DateTime?> getLastBackupTime() async {
    final timestamp = await _localDatabase.getMeta(_backupKey);
    if (timestamp == null) return null;
    return DateTime.tryParse(timestamp);
  }

  /// Download a backup from the cloud and restore it
  Future<bool> restoreBackup({required String backupId}) async {
    try {
      final response = await _httpClient.get(
        Uri.parse('${AppEnv.apiBaseUrl}/api/backups/$backupId'),
      ).timeout(const Duration(minutes: 5));

      if (response.statusCode >= 400) {
        throw Exception('Restore failed: ${response.statusCode}');
      }

      // backupJson = jsonDecode(response.body) as Map<String, dynamic>;
      // This is a destructive operation - only for emergency restoration
      // Implementar lógica de restauración según sea necesario
      return true;
    } catch (e) {
      throw Exception('Error during restore: $e');
    }
  }

  /// List available backups from the cloud
  Future<List<Map<String, dynamic>>> listBackups() async {
    try {
      final response = await _httpClient.get(
        Uri.parse('${AppEnv.apiBaseUrl}/api/backups/list'),
      );

      if (response.statusCode >= 400) {
        throw Exception('Failed to list backups: ${response.statusCode}');
      }

      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final backups = (json['backups'] as List<dynamic>?) ?? [];
      return backups.cast<Map<String, dynamic>>();
    } catch (e) {
      throw Exception('Error listing backups: $e');
    }
  }
}
