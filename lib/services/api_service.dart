import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../models/customer_model.dart';
import '../models/product_model.dart';
import '../models/order_model.dart';

class ApiService {
  static const String _defaultUrl = "https://dms.liaqatnavid.com/api";
  static const String _keyBaseUrl = "dms_base_url";
  static const String _keyToken = "dms_api_token";
  static const String _keyUserData = "dms_user_data";
  static const String _keyCompany = "dms_company_data";

  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;
  ApiService._internal();

  String? _cachedBaseUrl;
  String? _cachedToken;
  UserModel? _currentUser;
  Map<String, dynamic>? _companyInfo;

  UserModel? get currentUser => _currentUser;
  Map<String, dynamic>? get companyInfo => _companyInfo;
  bool get isAuthenticated => _cachedToken != null && _currentUser != null;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final savedUrl = prefs.getString(_keyBaseUrl);
    if (savedUrl == null || savedUrl.isEmpty) {
      _cachedBaseUrl = _defaultUrl;
      await prefs.setString(_keyBaseUrl, _defaultUrl);
    } else {
      _cachedBaseUrl = savedUrl;
    }
    _cachedToken = prefs.getString(_keyToken);
    final userJson = prefs.getString(_keyUserData);
    if (userJson != null) {
      try {
        _currentUser = UserModel.fromJson(jsonDecode(userJson));
      } catch (_) {}
    }
    final compJson = prefs.getString(_keyCompany);
    if (compJson != null) {
      try {
        _companyInfo = jsonDecode(compJson);
      } catch (_) {}
    }
  }

  Future<String> getBaseUrl() async {
    if (_cachedBaseUrl != null) return _cachedBaseUrl!;
    final prefs = await SharedPreferences.getInstance();
    final savedUrl = prefs.getString(_keyBaseUrl);
    if (savedUrl == null || savedUrl.isEmpty) {
      _cachedBaseUrl = _defaultUrl;
      await prefs.setString(_keyBaseUrl, _defaultUrl);
    } else {
      _cachedBaseUrl = savedUrl;
    }
    return _cachedBaseUrl!;
  }

  Future<void> setBaseUrl(String url) async {
    var formatted = url.trim();
    if (formatted.endsWith('/')) {
      formatted = formatted.substring(0, formatted.length - 1);
    }
    _cachedBaseUrl = formatted;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyBaseUrl, formatted);
  }

  String get currentBaseUrl => _cachedBaseUrl ?? _defaultUrl;

  Map<String, String> _headers([bool withAuth = true]) {
    final headers = {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (withAuth && _cachedToken != null) {
      headers['Authorization'] = 'Bearer $_cachedToken';
    }
    return headers;
  }

  // Ping test
  Future<Map<String, dynamic>> testConnection([String? testUrl]) async {
    final target = (testUrl != null && testUrl.trim().isNotEmpty) ? testUrl.trim() : await getBaseUrl();
    var cleanTarget = target.endsWith('/') ? target.substring(0, target.length - 1) : target;
    try {
      final res = await http.get(
        Uri.parse('$cleanTarget/ping'),
        headers: {'Accept': 'application/json'},
      ).timeout(const Duration(seconds: 7));

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        return {
          'success': true,
          'message': data['message'] ?? 'Connected successfully',
          'company': data['company_name'] ?? 'DMS Portal',
        };
      }
      return {
        'success': false,
        'message': 'HTTP Status ${res.statusCode}',
      };
    } catch (e) {
      return {
        'success': false,
        'message': e.toString(),
      };
    }
  }

  // User Login
  Future<Map<String, dynamic>> login(String username, String password, {String? deviceName}) async {
    final baseUrl = await getBaseUrl();
    try {
      final res = await http.post(
        Uri.parse('$baseUrl/login'),
        headers: _headers(false),
        body: jsonEncode({
          'username': username.trim(),
          'password': password,
          'device_name': deviceName ?? 'Android Mobile Device',
        }),
      ).timeout(const Duration(seconds: 12));

      final data = jsonDecode(res.body);
      if (res.statusCode == 200 && data['success'] == true) {
        _cachedToken = data['token'];
        _currentUser = UserModel.fromJson(data['user']);
        _companyInfo = data['company'];

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_keyToken, _cachedToken!);
        await prefs.setString(_keyUserData, jsonEncode(_currentUser!.toJson()));
        if (_companyInfo != null) {
          await prefs.setString(_keyCompany, jsonEncode(_companyInfo!));
        }

        return {
          'success': true,
          'message': data['message'] ?? 'Login successful',
          'user': _currentUser,
        };
      } else {
        return {
          'success': false,
          'access_closed': data['access_closed'] == true || res.statusCode == 403,
          'message': data['message'] ?? 'Login failed. Please check credentials.',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'access_closed': false,
        'message': 'Network error: Unable to reach server. Please check your Server URL and internet connection.',
      };
    }
  }

  // Forgot Password Request
  Future<Map<String, dynamic>> forgotPassword(String account) async {
    final baseUrl = await getBaseUrl();
    try {
      final res = await http.post(
        Uri.parse('$baseUrl/forgot-password'),
        headers: _headers(false),
        body: jsonEncode({'account': account.trim()}),
      ).timeout(const Duration(seconds: 12));

      final data = jsonDecode(res.body);
      return {
        'success': data['success'] == true,
        'message': data['message'] ?? (res.statusCode == 200 ? 'Request processed successfully' : 'Account request failed'),
        'admin_contact': data['admin_contact'],
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Network error: Unable to contact server. Please verify your Server URL.',
      };
    }
  }

  // Live Access Check (verifies if Grant Software Login Access was closed from Web Portal)
  Future<Map<String, dynamic>> checkAccess() async {
    if (_cachedToken == null) {
      return {'success': false, 'access_closed': true, 'message': 'No active session'};
    }
    final baseUrl = await getBaseUrl();
    try {
      final res = await http.get(
        Uri.parse('$baseUrl/check-access'),
        headers: _headers(true),
      ).timeout(const Duration(seconds: 8));

      final data = jsonDecode(res.body);
      if (res.statusCode == 200 && data['success'] == true) {
        if (data['user'] is Map<String, dynamic>) {
          _currentUser = UserModel.fromJson(data['user'] as Map<String, dynamic>);
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString(_keyUserData, jsonEncode(_currentUser!.toJson()));
        }
        return {'success': true, 'access_closed': false, 'user': _currentUser};
      } else {
        // Access revoked or closed from Web Portal
        await logout();
        return {
          'success': false,
          'access_closed': true,
          'message': data['message'] ?? 'Software Login Access has been closed from Web Portal.',
        };
      }
    } catch (e) {
      // Offline in field: don't log out on harmless network blip
      return {'success': true, 'access_closed': false, 'offline': true};
    }
  }

  // User Logout
  Future<void> logout() async {
    try {
      final baseUrl = await getBaseUrl();
      if (_cachedToken != null) {
        await http.post(
          Uri.parse('$baseUrl/logout'),
          headers: _headers(true),
        ).timeout(const Duration(seconds: 5));
      }
    } catch (_) {}

    _cachedToken = null;
    _currentUser = null;
    _companyInfo = null;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyToken);
    await prefs.remove(_keyUserData);
    await prefs.remove(_keyCompany);
  }

  // Dashboard Stats
  Future<Map<String, dynamic>> fetchDashboard() async {
    final baseUrl = await getBaseUrl();
    final res = await http.get(
      Uri.parse('$baseUrl/dashboard'),
      headers: _headers(),
    ).timeout(const Duration(seconds: 10));

    if (res.statusCode == 200) {
      final json = jsonDecode(res.body);
      if (json['permissions'] is List && _currentUser != null) {
        final perms = (json['permissions'] as List).map((e) => e.toString()).toList();
        _currentUser = _currentUser!.copyWithPermissions(perms);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_keyUserData, jsonEncode(_currentUser!.toJson()));
      }
      return json['data'] ?? {};
    }
    throw Exception('Failed to load dashboard: ${res.statusCode}');
  }

  // Customers / Dealers
  Future<List<CustomerModel>> fetchCustomers({String? query, int? areaId}) async {
    final baseUrl = await getBaseUrl();
    var uri = Uri.parse('$baseUrl/customers');
    final queryParams = <String, String>{};
    if (query != null && query.isNotEmpty) queryParams['query'] = query;
    if (areaId != null && areaId > 0) queryParams['area_id'] = areaId.toString();

    if (queryParams.isNotEmpty) {
      uri = uri.replace(queryParameters: queryParams);
    }

    final res = await http.get(uri, headers: _headers()).timeout(const Duration(seconds: 12));
    if (res.statusCode == 200) {
      final json = jsonDecode(res.body);
      final List rawList = json['data'] ?? [];
      return rawList.map((e) => CustomerModel.fromJson(e as Map<String, dynamic>)).toList();
    }
    throw Exception('Failed to load customers');
  }

  // Products Catalog
  Future<List<ProductModel>> fetchProducts({String? query, int? categoryId}) async {
    final baseUrl = await getBaseUrl();
    var uri = Uri.parse('$baseUrl/products');
    final queryParams = <String, String>{};
    if (query != null && query.isNotEmpty) queryParams['query'] = query;
    if (categoryId != null && categoryId > 0) queryParams['category_id'] = categoryId.toString();

    if (queryParams.isNotEmpty) {
      uri = uri.replace(queryParameters: queryParams);
    }

    final res = await http.get(uri, headers: _headers()).timeout(const Duration(seconds: 12));
    if (res.statusCode == 200) {
      final json = jsonDecode(res.body);
      final List rawList = json['data'] ?? [];
      return rawList.map((e) => ProductModel.fromJson(e as Map<String, dynamic>)).toList();
    }
    throw Exception('Failed to load products');
  }

  // Orders List
  Future<List<OrderModel>> fetchOrders({String? status}) async {
    final baseUrl = await getBaseUrl();
    var uri = Uri.parse('$baseUrl/orders');
    if (status != null && status.isNotEmpty && status.toLowerCase() != 'all') {
      uri = uri.replace(queryParameters: {'status': status.toLowerCase()});
    }

    final res = await http.get(uri, headers: _headers()).timeout(const Duration(seconds: 12));
    if (res.statusCode == 200) {
      final json = jsonDecode(res.body);
      final List rawList = json['data'] ?? [];
      return rawList.map((e) => OrderModel.fromJson(e as Map<String, dynamic>)).toList();
    }
    throw Exception('Failed to load orders');
  }

  // Order Details
  Future<OrderModel> fetchOrderDetails(int orderId) async {
    final baseUrl = await getBaseUrl();
    final res = await http.get(
      Uri.parse('$baseUrl/orders/$orderId'),
      headers: _headers(),
    ).timeout(const Duration(seconds: 10));

    if (res.statusCode == 200) {
      final json = jsonDecode(res.body);
      return OrderModel.fromJson(json['data'] as Map<String, dynamic>);
    }
    throw Exception('Failed to load order details');
  }

  // Create & Book Order
  Future<Map<String, dynamic>> submitOrder({
    required int dealerId,
    required String paymentMode,
    double paidAmount = 0.0,
    double discountAmount = 0.0,
    String? remarks,
    String? orderDate,
    required List<OrderItemModel> items,
  }) async {
    final baseUrl = await getBaseUrl();
    final payload = {
      'dealer_id': dealerId,
      'payment_mode': paymentMode,
      'paid_amount': paidAmount,
      'discount_amount': discountAmount,
      'remarks': remarks ?? 'Booked remotely via Mobile App',
      'order_date': orderDate ?? DateTime.now().toIso8601String(),
      'items': items.map((i) => i.toOrderPayload()).toList(),
    };

    final res = await http.post(
      Uri.parse('$baseUrl/orders'),
      headers: _headers(),
      body: jsonEncode(payload),
    ).timeout(const Duration(seconds: 15));

    final data = jsonDecode(res.body);
    if ((res.statusCode == 200 || res.statusCode == 201) && data['success'] == true) {
      return {
        'success': true,
        'message': data['message'] ?? 'Order booked successfully!',
        'order_id': data['order_id'],
        'order_code': data['order_code'],
      };
    } else {
      return {
        'success': false,
        'message': data['message'] ?? 'Failed to submit order',
      };
    }
  }

  // Approve Order -> Convert to Sales Invoice
  Future<Map<String, dynamic>> approveOrder(int orderId) async {
    final baseUrl = await getBaseUrl();
    final res = await http.post(
      Uri.parse('$baseUrl/orders/$orderId/approve'),
      headers: _headers(),
    ).timeout(const Duration(seconds: 15));
    final data = jsonDecode(res.body);
    return {
      'success': res.statusCode == 200 && data['success'] == true,
      'message': data['message'] ?? 'Operation failed',
      'sales_id': data['sales_id'],
      'sale_code': data['sale_code'],
    };
  }

  // Sales Invoices List
  Future<List<Map<String, dynamic>>> fetchSales({String? status}) async {
    final baseUrl = await getBaseUrl();
    var uri = Uri.parse('$baseUrl/sales');
    if (status != null && status.isNotEmpty && status.toLowerCase() != 'all') {
      uri = uri.replace(queryParameters: {'status': status.toLowerCase()});
    }
    final res = await http.get(uri, headers: _headers()).timeout(const Duration(seconds: 12));
    if (res.statusCode == 200) {
      final json = jsonDecode(res.body);
      return List<Map<String, dynamic>>.from(json['data'] ?? []);
    }
    final err = jsonDecode(res.body);
    throw Exception(err['message'] ?? 'Failed to load sales');
  }

  // Sales Invoice Detail
  Future<Map<String, dynamic>> fetchSaleDetails(int saleId) async {
    final baseUrl = await getBaseUrl();
    final res = await http.get(
      Uri.parse('$baseUrl/sales/$saleId'),
      headers: _headers(),
    ).timeout(const Duration(seconds: 10));
    if (res.statusCode == 200) {
      final json = jsonDecode(res.body);
      return Map<String, dynamic>.from(json['data'] ?? {});
    }
    throw Exception('Failed to load sale details');
  }

  // Vouchers List
  Future<List<Map<String, dynamic>>> fetchVouchers({String? type}) async {
    final baseUrl = await getBaseUrl();
    var uri = Uri.parse('$baseUrl/vouchers');
    if (type != null && type.isNotEmpty && type != 'ALL') {
      uri = uri.replace(queryParameters: {'type': type});
    }
    final res = await http.get(uri, headers: _headers()).timeout(const Duration(seconds: 12));
    if (res.statusCode == 200) {
      final json = jsonDecode(res.body);
      return List<Map<String, dynamic>>.from(json['data'] ?? []);
    }
    final err = jsonDecode(res.body);
    throw Exception(err['message'] ?? 'Failed to load vouchers');
  }

  // Cash & Bank Accounts
  Future<Map<String, dynamic>> fetchCashBankAccounts() async {
    final baseUrl = await getBaseUrl();
    final res = await http.get(
      Uri.parse('$baseUrl/cash-bank-accounts'),
      headers: _headers(),
    ).timeout(const Duration(seconds: 10));
    if (res.statusCode == 200) {
      return jsonDecode(res.body) as Map<String, dynamic>;
    }
    return {'cash_accounts': [], 'bank_accounts': []};
  }

  // Create Receipt Voucher
  Future<Map<String, dynamic>> createReceipt({
    required int dealerId,
    required double amount,
    required String paymentMode,
    int? cashAccountId,
    int? bankAccountId,
    String? narration,
  }) async {
    final baseUrl = await getBaseUrl();
    final res = await http.post(
      Uri.parse('$baseUrl/vouchers/receipt'),
      headers: _headers(),
      body: jsonEncode({
        'dealer_id': dealerId,
        'amount': amount,
        'payment_mode': paymentMode,
        'cash_account_id': cashAccountId,
        'bank_account_id': bankAccountId,
        'narration': narration ?? '',
      }),
    ).timeout(const Duration(seconds: 12));
    final data = jsonDecode(res.body);
    return {
      'success': (res.statusCode == 200 || res.statusCode == 201) && data['success'] == true,
      'message': data['message'] ?? 'Failed to create receipt',
      'code': data['code'],
    };
  }

  // Dealer Ledger
  Future<Map<String, dynamic>> fetchDealerLedger(int dealerId) async {
    final baseUrl = await getBaseUrl();
    final res = await http.get(
      Uri.parse('$baseUrl/ledger/dealer/$dealerId'),
      headers: _headers(),
    ).timeout(const Duration(seconds: 12));
    if (res.statusCode == 200) {
      return jsonDecode(res.body) as Map<String, dynamic>;
    }
    final err = jsonDecode(res.body);
    throw Exception(err['message'] ?? 'Failed to load dealer ledger');
  }

  // Business Reports Summary
  Future<Map<String, dynamic>> fetchReportsSummary() async {
    final baseUrl = await getBaseUrl();
    final res = await http.get(
      Uri.parse('$baseUrl/reports/summary'),
      headers: _headers(),
    ).timeout(const Duration(seconds: 12));
    if (res.statusCode == 200) {
      final json = jsonDecode(res.body);
      return Map<String, dynamic>.from(json['data'] ?? {});
    }
    final err = jsonDecode(res.body);
    throw Exception(err['message'] ?? 'Failed to load reports');
  }

  // Create Draft Sale Invoice
  Future<Map<String, dynamic>> createSale({
    required int dealerId,
    required List<Map<String, dynamic>> items,
    double paidAmount = 0,
    double discountAmount = 0,
    String? remarks,
  }) async {
    final baseUrl = await getBaseUrl();
    final res = await http.post(
      Uri.parse('$baseUrl/sales'),
      headers: _headers(),
      body: jsonEncode({
        'dealer_id': dealerId,
        'paid_amount': paidAmount,
        'discount_amount': discountAmount,
        'remarks': remarks ?? '',
        'items': items,
      }),
    ).timeout(const Duration(seconds: 15));
    final data = jsonDecode(res.body);
    return {
      'success': (res.statusCode == 200 || res.statusCode == 201) && data['success'] == true,
      'message': data['message'] ?? 'Failed to create sale',
      'code': data['code'],
    };
  }

  // Sales Returns
  Future<List<Map<String, dynamic>>> fetchSalesReturns() async {
    final baseUrl = await getBaseUrl();
    final res = await http.get(Uri.parse('$baseUrl/sales-returns'), headers: _headers()).timeout(const Duration(seconds: 12));
    if (res.statusCode == 200) {
      final json = jsonDecode(res.body);
      return List<Map<String, dynamic>>.from(json['data'] ?? []);
    }
    final err = jsonDecode(res.body);
    throw Exception(err['message'] ?? 'Failed to load sales returns');
  }

  Future<Map<String, dynamic>> fetchSalesReturnDetails(int id) async {
    final baseUrl = await getBaseUrl();
    final res = await http.get(Uri.parse('$baseUrl/sales-returns/$id'), headers: _headers()).timeout(const Duration(seconds: 10));
    if (res.statusCode == 200) {
      return Map<String, dynamic>.from(jsonDecode(res.body)['data'] ?? {});
    }
    throw Exception('Failed to load sales return details');
  }

  Future<Map<String, dynamic>> createSalesReturn({
    required int dealerId,
    required List<Map<String, dynamic>> items,
    String? remarks,
  }) async {
    final baseUrl = await getBaseUrl();
    final res = await http.post(
      Uri.parse('$baseUrl/sales-returns'),
      headers: _headers(),
      body: jsonEncode({'dealer_id': dealerId, 'items': items, 'remarks': remarks ?? ''}),
    ).timeout(const Duration(seconds: 15));
    final data = jsonDecode(res.body);
    return {
      'success': (res.statusCode == 200 || res.statusCode == 201) && data['success'] == true,
      'message': data['message'] ?? 'Failed to create sales return',
      'code': data['code'],
    };
  }

  // Vendors
  Future<List<Map<String, dynamic>>> fetchVendors() async {
    final baseUrl = await getBaseUrl();
    final res = await http.get(Uri.parse('$baseUrl/vendors'), headers: _headers()).timeout(const Duration(seconds: 12));
    if (res.statusCode == 200) {
      return List<Map<String, dynamic>>.from(jsonDecode(res.body)['data'] ?? []);
    }
    final err = jsonDecode(res.body);
    throw Exception(err['message'] ?? 'Failed to load vendors');
  }

  // Purchases
  Future<List<Map<String, dynamic>>> fetchPurchases({String? status}) async {
    final baseUrl = await getBaseUrl();
    var uri = Uri.parse('$baseUrl/purchases');
    if (status != null && status.isNotEmpty && status.toLowerCase() != 'all') {
      uri = uri.replace(queryParameters: {'status': status.toLowerCase()});
    }
    final res = await http.get(uri, headers: _headers()).timeout(const Duration(seconds: 12));
    if (res.statusCode == 200) {
      return List<Map<String, dynamic>>.from(jsonDecode(res.body)['data'] ?? []);
    }
    final err = jsonDecode(res.body);
    throw Exception(err['message'] ?? 'Failed to load purchases');
  }

  Future<Map<String, dynamic>> fetchPurchaseDetails(int id) async {
    final baseUrl = await getBaseUrl();
    final res = await http.get(Uri.parse('$baseUrl/purchases/$id'), headers: _headers()).timeout(const Duration(seconds: 10));
    if (res.statusCode == 200) {
      return Map<String, dynamic>.from(jsonDecode(res.body)['data'] ?? {});
    }
    throw Exception('Failed to load purchase details');
  }

  Future<Map<String, dynamic>> createPurchase({
    required int vendorId,
    required List<Map<String, dynamic>> items,
    double paidAmount = 0,
    String? remarks,
  }) async {
    final baseUrl = await getBaseUrl();
    final res = await http.post(
      Uri.parse('$baseUrl/purchases'),
      headers: _headers(),
      body: jsonEncode({
        'vendor_id': vendorId,
        'paid_amount': paidAmount,
        'remarks': remarks ?? '',
        'items': items,
      }),
    ).timeout(const Duration(seconds: 15));
    final data = jsonDecode(res.body);
    return {
      'success': (res.statusCode == 200 || res.statusCode == 201) && data['success'] == true,
      'message': data['message'] ?? 'Failed to create purchase',
      'code': data['code'],
    };
  }

  // Purchase Returns
  Future<List<Map<String, dynamic>>> fetchPurchaseReturns() async {
    final baseUrl = await getBaseUrl();
    final res = await http.get(Uri.parse('$baseUrl/purchase-returns'), headers: _headers()).timeout(const Duration(seconds: 12));
    if (res.statusCode == 200) {
      return List<Map<String, dynamic>>.from(jsonDecode(res.body)['data'] ?? []);
    }
    final err = jsonDecode(res.body);
    throw Exception(err['message'] ?? 'Failed to load purchase returns');
  }

  Future<Map<String, dynamic>> fetchPurchaseReturnDetails(int id) async {
    final baseUrl = await getBaseUrl();
    final res = await http.get(Uri.parse('$baseUrl/purchase-returns/$id'), headers: _headers()).timeout(const Duration(seconds: 10));
    if (res.statusCode == 200) {
      return Map<String, dynamic>.from(jsonDecode(res.body)['data'] ?? {});
    }
    throw Exception('Failed to load purchase return details');
  }

  Future<Map<String, dynamic>> createPurchaseReturn({
    required int vendorId,
    required List<Map<String, dynamic>> items,
    String? remarks,
  }) async {
    final baseUrl = await getBaseUrl();
    final res = await http.post(
      Uri.parse('$baseUrl/purchase-returns'),
      headers: _headers(),
      body: jsonEncode({'vendor_id': vendorId, 'items': items, 'remarks': remarks ?? ''}),
    ).timeout(const Duration(seconds: 15));
    final data = jsonDecode(res.body);
    return {
      'success': (res.statusCode == 200 || res.statusCode == 201) && data['success'] == true,
      'message': data['message'] ?? 'Failed to create purchase return',
      'code': data['code'],
    };
  }
}
