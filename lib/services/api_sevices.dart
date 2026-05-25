import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  static const String baseUrl = "http://10.0.2.2:5000/api";

  // ─────────────────────── AUTH ───────────────────────

  // Register Landlord
  static Future<Map<String, dynamic>> registerLandlord({
    required String propertyName,
    required String name,
    required String phone,
    required String password,
  }) async {
    final url = Uri.parse('$baseUrl/auth/register-landlord');

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'property_name': propertyName,
          'name': name,
          'phone': phone,
          'password': password,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': data['success'] ?? false,
          'message': data['message'] ?? 'Unknown response',
        };
      } else {
        return {
          'success': false,
          'message': 'Server error: ${response.statusCode}',
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  // Register Tenant
  static Future<Map<String, dynamic>> registerTenant({
    required int propertyId,
    required String name,
    required String room,
    required String phone,
    required String password,
  }) async {
    final url = Uri.parse('$baseUrl/auth/register-tenant');

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'property_id': propertyId,
          'name': name,
          'room_number': room,
          'phone': phone,
          'password': password,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': data['success'] ?? false,
          'message': data['message'] ?? 'Unknown response',
        };
      } else {
        return {
          'success': false,
          'message': 'Server error: ${response.statusCode}',
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'Error: $e'};
    }
  }

  // Landlord Login
  static Future<Map<String, dynamic>> loginLandlord({
    required String propertyName,
    required String name,
    required String password,
  }) async {
    final url = Uri.parse('$baseUrl/auth/login-landlord');

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'property_name': propertyName,
          'name': name,
          'password': password,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Login successful',
          'data': data['data'] ?? {},
        };
      } else {
        return {'success': false, 'message': data['message'] ?? 'Login failed'};
      }
    } catch (e) {
      return {'success': false, 'message': 'Login error: $e'};
    }
  }

  // Tenant Login
  static Future<Map<String, dynamic>> loginTenant({
    required int propertyId,
    required String name,
    required String password,
  }) async {
    final url = Uri.parse('$baseUrl/auth/login-tenant');

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'property_id': propertyId,
          'name': name,
          'password': password,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data['success'] == true) {
        return {
          'success': true,
          'message': data['message'] ?? 'Login successful',
          'data': data['data'] ?? {},
        };
      } else {
        return {'success': false, 'message': data['message'] ?? 'Login failed'};
      }
    } catch (e) {
      return {'success': false, 'message': 'Login error: $e'};
    }
  }

  /// Request a reset link to be emailed
  static Future<bool> forgotPassword(String email) async {
    final res = await http.post(
      Uri.parse('$baseUrl/auth/forgot-password'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email}),
    );
    return res.statusCode == 200;
  }

  /// Actually perform the reset using token
  static Future<bool> resetPassword({
    required String token,
    required String newPassword,
  }) async {
    final res = await http.post(
      Uri.parse('$baseUrl/auth/reset-password'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'token': token, 'newPassword': newPassword}),
    );
    return res.statusCode == 200;
  }

  static Future<List<Map<String, dynamic>>> getProperties() async {
    final url = Uri.parse('$baseUrl/auth/properties');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return List<Map<String, dynamic>>.from(data['properties']);
      }
    } catch (e) {
      print('Error fetching properties: $e');
    }
    return [];
  }

  static Future<String> getTenantPhone(int tenantId) async {
    final url = Uri.parse('$baseUrl/tenant-phone/$tenantId');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['phone'] ?? '';
      } else {
        throw Exception('Failed to fetch phone: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching phone: $e');
    }
  }

  // ─────────────────────── WALLET ───────────────────────

  static Future<double> getWalletBalance(int tenantId) async {
    final res = await http.get(Uri.parse('$baseUrl/wallet/balance/$tenantId'));
    if (res.statusCode != 200) throw Exception('Failed to fetch balance');
    return double.parse(jsonDecode(res.body)['balance'] ?? '0');
  }

  static Future<bool> depositToWallet(int tenantId, double amount) async {
    final res = await http.post(
      Uri.parse('$baseUrl/wallet/deposit'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'tenant_id': tenantId, 'amount': amount}),
    );
    return res.statusCode == 200;
  }

  static Future<bool> payFromWallet(int tenantId, double amount) async {
    final res = await http.post(
      Uri.parse('$baseUrl/wallet/pay-from-wallet'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'tenant_id': tenantId, 'amount': amount}),
    );
    return res.statusCode == 200;
  }

  // ─────────────────────── M-PESA PAYMENTS ───────────────────────

  static Future<bool> initiateMpesaPayment(
    int tenantId,
    String phone,
    double amount,
  ) async {
    final response = await http.post(
      Uri.parse('$baseUrl/payments/pay'),
      headers: {"Content-Type": "application/json"},
      body: json.encode({
        "tenant_id": tenantId,
        "phone": phone,
        "amount": amount,
      }),
    );

    return response.statusCode == 200;
  }

  // ─────────────────────── PAYMENTS ───────────────────────

  // Fetch tenants for a landlord
  static Future<Map<String, dynamic>> getTenantsWithPayments(
    int landlordId,
  ) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/payments/landlord/$landlordId/tenants'),
      );
      print(
        'getTenantsWithPayments Status: ${response.statusCode}, Body: ${response.body}',
      );
      if (response.statusCode == 200) {
        final body = jsonDecode(response.body);
        final List<Map<String, dynamic>> tenants =
            List<Map<String, dynamic>>.from(body['tenants'] ?? []);
        return {'success': true, 'data': tenants};
      } else {
        return {
          'success': false,
          'message': 'Server error: ${response.statusCode}',
        };
      }
    } catch (e) {
      return {'success': false, 'message': 'Network or parsing error: $e'};
    }
  }

  // Fetch tenant payments
  static Future<List<dynamic>> getTenantPayments(int tenantId) async {
    try {
      final res = await http.get(
        Uri.parse('$baseUrl/payments/tenant/$tenantId'),
      );
      print('getTenantPayments Status: ${res.statusCode}, Body: ${res.body}');

      if (res.statusCode != 200) {
        throw Exception('Failed to fetch payments: ${res.statusCode}');
      }

      final body = jsonDecode(res.body);
      return body['payments'] ?? [];
    } catch (e) {
      print('Error fetching payments: $e');
      return [];
    }
  }

  static Future<void> downloadReceipt(Map<String, dynamic> payment) async {
    print("Receipt for payment ID ${payment['id']} downloaded.");
  }
}
