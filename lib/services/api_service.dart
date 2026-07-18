import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/auth_session.dart';
import '../models/restaurant_models.dart';
import 'session_storage.dart';

class ApiException implements Exception {
  ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class ApiService {
  ApiService({SessionStorage? sessionStorage})
      : _sessionStorage = sessionStorage ?? SessionStorage();

  // Android emulator uses 10.0.2.2 to access the computer running .NET.
  // Change this when using a real phone, for example: --dart-define=API_BASE_URL=http://192.168.1.10:5083
  static const baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:5083',
  );

  final SessionStorage _sessionStorage;

  Future<AuthSession> login(String email, String password) async {
    final response = await _send(
      'POST',
      '/api/auth/login',
      body: {'email': email, 'password': password},
      needsToken: false,
    );
    _checkResponse(response);

    final session = AuthSession.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
    await _sessionStorage.save(session);
    return session;
  }

  Future<void> logout() async {
    try {
      final response = await _send('POST', '/api/auth/logout');
      _checkResponse(response);
    } finally {
      await _sessionStorage.clear();
    }
  }

  Future<List<RestaurantTable>> getTables() async {
    final response = await _send('GET', '/api/tables');
    _checkResponse(response);
    return _readList(response.body, RestaurantTable.fromJson);
  }

  Future<List<MenuItem>> getMenu() async {
    final response = await _send('GET', '/api/menu', needsToken: false);
    _checkResponse(response);
    return _readList(response.body, MenuItem.fromJson);
  }

  Future<RestaurantOrder> getOrder(String orderId) async {
    final response = await _send('GET', '/api/orders/$orderId');
    _checkResponse(response);
    return RestaurantOrder.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    );
  }

  Future<void> sendOrder({
    required String tableId,
    required String? currentOrderId,
    required List<CartItem> items,
  }) async {
    String orderId;

    if (currentOrderId == null) {
      final response = await _send(
        'POST',
        '/api/orders',
        body: {'tableId': tableId, 'items': items.map((item) => item.toOrderJson()).toList()},
      );
      _checkResponse(response);
      orderId = (jsonDecode(response.body) as Map<String, dynamic>)['orderId'] as String;
    } else {
      orderId = currentOrderId;
      for (final item in items) {
        final response = await _send(
          'POST',
          '/api/order-items',
          body: {
            'orderId': orderId,
            ...item.toOrderJson(),
          },
        );
        _checkResponse(response);
      }
    }

    final confirmResponse = await _send('POST', '/api/orders/$orderId/confirm');
    _checkResponse(confirmResponse);
  }

  Future<List<RestaurantOrder>> getKitchenOrders(String type) async {
    final response = await _send('GET', '/api/kitchen/orders?type=$type');
    _checkResponse(response);
    return _readList(response.body, RestaurantOrder.fromJson);
  }

  Future<void> markOrderPreparing(String orderId) => _postWithoutBody(
        '/api/kitchen/orders/$orderId/preparing',
      );

  Future<void> markOrderReady(String orderId) => _postWithoutBody(
        '/api/kitchen/orders/$orderId/ready',
      );

  Future<void> markItemReady(String itemId) => _postWithoutBody(
        '/api/kitchen/items/$itemId/ready',
      );

  Future<void> _postWithoutBody(String path) async {
    final response = await _send('POST', path);
    _checkResponse(response);
  }

  List<T> _readList<T>(
    String body,
    T Function(Map<String, dynamic>) fromJson,
  ) async {
    final list = jsonDecode(body) as List<dynamic>;
    return list.map((item) => fromJson(item as Map<String, dynamic>)).toList();
  }

  Future<http.Response> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    bool needsToken = true,
    bool isRetry = false,
  }) async {
    final headers = <String, String>{'Accept': 'application/json'};
    if (body != null) {
      headers['Content-Type'] = 'application/json; charset=utf-8';
    }

    if (needsToken) {
      final session = await _sessionStorage.load();
      if (session == null) {
        throw ApiException('Bạn chưa đăng nhập.');
      }
      headers['Authorization'] = 'Bearer ${session.token}';
    }

    final url = Uri.parse('$baseUrl$path');
    late http.Response response;
    switch (method) {
      case 'GET':
        response = await http.get(url, headers: headers);
        break;
      case 'POST':
        response = await http.post(
          url,
          headers: headers,
          body: body == null ? null : jsonEncode(body),
        );
        break;
      default:
        throw ApiException('HTTP method $method chưa được hỗ trợ.');
    }

    // Access token expires after 60 minutes. Refresh it once then repeat the request.
    if (response.statusCode == 401 && needsToken && !isRetry) {
      final refreshed = await _refreshToken();
      if (refreshed) {
        return _send(method, path, body: body, needsToken: needsToken, isRetry: true);
      }
      await _sessionStorage.clear();
    }

    return response;
  }

  Future<bool> _refreshToken() async {
    final session = await _sessionStorage.load();
    if (session == null) {
      return false;
    }

    final response = await http.post(
      Uri.parse('$baseUrl/api/auth/refresh-token'),
      headers: const {'Content-Type': 'application/json; charset=utf-8'},
      body: jsonEncode({'token': session.token, 'refreshToken': session.refreshToken}),
    );

    if (response.statusCode != 200) {
      return false;
    }

    await _sessionStorage.save(
      AuthSession.fromJson(jsonDecode(response.body) as Map<String, dynamic>),
    );
    return true;
  }

  void _checkResponse(http.Response response) {
    if (response.statusCode >= 200 && response.statusCode < 300) {
      return;
    }

    String message = 'Server trả lỗi ${response.statusCode}.';
    try {
      final data = jsonDecode(response.body);
      if (data is Map<String, dynamic> && data['message'] != null) {
        message = data['message'] as String;
      } else if (data is String) {
        message = data;
      }
    } catch (_) {
      if (response.body.isNotEmpty) {
        message = response.body;
      }
    }
    throw ApiException(message);
  }
}
