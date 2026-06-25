import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../core/config/app_env.dart';
import '../../domain/models/product.dart';
import '../../domain/models/proforma.dart';
import '../../domain/models/store.dart';


class ApiClient {
  final http.Client _httpClient;

  ApiClient({http.Client? httpClient}) : _httpClient = httpClient ?? http.Client();

  Uri _uri(String path, [Map<String, String>? queryParams]) {
    final base = Uri.parse(AppEnv.apiBaseUrl);
    return base.replace(path: path, queryParameters: queryParams);
  }

  Future<void> pushProducts(List<Product> products, {required String storeId}) async {
    if (products.isEmpty) {
      return;
    }

    final response = await _httpClient.post(
      _uri('/api/products/sync'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'items': products.map((e) => e.toApiJson(storeId: storeId)).toList()}),
    );

    if (response.statusCode >= 400) {
      throw Exception('No se pudieron sincronizar productos');
    }
  }

  Future<void> pushProformas(List<Proforma> proformas, {required String storeId}) async {
    if (proformas.isEmpty) {
      return;
    }

    final response = await _httpClient.post(
      _uri('/api/proformas/sync'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'items': proformas.map((e) => e.toApiJson(storeId: storeId)).toList()}),
    );

    if (response.statusCode >= 400) {
      throw Exception('No se pudieron sincronizar proformas');
    }
  }

  Future<List<Product>> pullProducts(String? updatedAfter, {required String storeId}) async {
    final queryParams = <String, String>{'storeId': storeId};
    if (updatedAfter != null) {
      queryParams['updatedAfter'] = updatedAfter;
    }

    final response = await _httpClient.get(
      _uri('/api/products', queryParams),
    );

    if (response.statusCode >= 400) {
      throw Exception('No se pudieron descargar productos');
    }

    final payload = jsonDecode(response.body) as Map<String, dynamic>;
    final data = payload['data'] as List<dynamic>;
    return data
        .map((item) => Product.fromApiJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<List<Proforma>> pullProformas(String? updatedAfter, {required String storeId}) async {
    final queryParams = <String, String>{'storeId': storeId};
    if (updatedAfter != null) {
      queryParams['updatedAfter'] = updatedAfter;
    }

    final response = await _httpClient.get(
      _uri('/api/proformas', queryParams),
    );

    if (response.statusCode >= 400) {
      throw Exception('No se pudieron descargar proformas');
    }

    final payload = jsonDecode(response.body) as Map<String, dynamic>;
    final data = payload['data'] as List<dynamic>;
    return data
        .map((item) => Proforma.fromApiJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<Map<String, String>> uploadProductImage({
    required String productId,
    required String imagePath,
    String? oldPublicId,
  }) async {
    final request = http.MultipartRequest(
      'POST',
      _uri('/api/products/$productId/image'),
    );

    if (oldPublicId != null && oldPublicId.isNotEmpty) {
      request.fields['oldPublicId'] = oldPublicId;
    }

    request.files.add(
      await http.MultipartFile.fromPath('image', imagePath),
    );

    final streamed = await request.send();
    final body = await streamed.stream.bytesToString();
    if (streamed.statusCode >= 400) {
      throw Exception('No se pudo subir la imagen: $body');
    }

    final payload = jsonDecode(body) as Map<String, dynamic>;
    final data = payload['data'] as Map<String, dynamic>;
    return {
      'imageUrl': (data['imageUrl'] as String?) ?? '',
      'imagePublicId': (data['imagePublicId'] as String?) ?? '',
      'format': (data['format'] as String?) ?? 'webp',
      'bytes': ((data['bytes'] as num?) ?? 0).toString(),
      'originalBytes': ((data['originalBytes'] as num?) ?? 0).toString(),
    };
  }

  Future<void> syncStore(Store store) async {
    final response = await _httpClient.post(
      _uri('/api/stores'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(store.toJson()),
    );

    if (response.statusCode == 409) {
      return;
    }

    if (response.statusCode >= 400) {
      throw Exception('No se pudo sincronizar la tienda: ${response.body}');
    }
  }

  Future<Store?> lookupStoreByName(String name) async {
    final response = await _httpClient.post(
      _uri('/api/stores/lookup'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'name': name}),
    );

    if (response.statusCode == 404) {
      return null;
    }

    if (response.statusCode >= 400) {
      throw Exception('Error al buscar tienda: ${response.body}');
    }

    final payload = jsonDecode(response.body) as Map<String, dynamic>;
    final data = payload['data'] as Map<String, dynamic>;
    return Store.fromJson(data);
  }

  Future<Map<String, dynamic>> parseDocumentWithHybridAi({
    required String documentType,
    required String ocrText,
    String? imageBase64,
    String language = 'es',
  }) async {
    final payload = <String, dynamic>{
      'documentType': documentType,
      'ocrText': ocrText,
      'language': language,
    };

    if (imageBase64 != null && imageBase64.isNotEmpty) {
      payload['imageBase64'] = imageBase64;
    }

    final response = await _httpClient.post(
      _uri('/api/vision/parse'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );

    if (response.statusCode >= 400) {
      throw Exception('No se pudo procesar OCR/IA: ${response.body}');
    }

    return jsonDecode(response.body) as Map<String, dynamic>;
  }
}
