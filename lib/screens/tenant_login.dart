import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:accommodationproject/screens/tenant_home.dart';
import 'ForgotPasswordScreen.dart';

import '../services/api_sevices.dart'; // Adjust if needed
//import 'tenant_home.dart';

class TenantLogin extends StatefulWidget {
  const TenantLogin({super.key});

  @override
  State<TenantLogin> createState() => _TenantLoginState();
}

class _TenantLoginState extends State<TenantLogin> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _loading = false;

  List<Map<String, dynamic>> _properties = [];
  int? _selectedPropertyId;

  @override
  void initState() {
    super.initState();
    fetchProperties();
  }

  Future<void> fetchProperties() async {
    final url = Uri.parse('http://10.0.2.2:5000/api/auth/properties');
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);

        if (!mounted) return;
        setState(() {
          _properties = List<Map<String, dynamic>>.from(
            data['properties'].map(
              (item) => {
                'id': item['id'], // KEEP AS INT
                'name': item['name'],
              },
            ),
          );
        });
      } else {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to load properties')),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error fetching properties: $e')));
    }
  }

  Future<void> _loginTenant() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
    });

    final result = await ApiService.loginTenant(
      propertyId: _selectedPropertyId!,
      name: _nameController.text.trim(),
      password: _passwordController.text.trim(),
    );

    setState(() {
      _loading = false;
    });

    if (result['success']) {
      final data = result['data'];
      final tenantId = data['id'];
      final propertyId = data['property_id'];

      final tenantName = data['name'];

      print("propertyId: $propertyId");
      print("tenantId: $tenantId");
      print("tenantName: $tenantName");

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder:
              (_) => TenantHome(
                propertyId: propertyId,
                tenantId: tenantId,
                tenantName: tenantName,
              ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result['message'] ?? 'Login failed')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tenant Login'),
        backgroundColor: Colors.green,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              DropdownButtonFormField<int>(
                value: _selectedPropertyId,
                decoration: const InputDecoration(labelText: 'Select Property'),
                items:
                    _properties.map((prop) {
                      return DropdownMenuItem<int>(
                        value: prop['id'],
                        child: Text(prop['name']),
                      );
                    }).toList(),
                onChanged: (value) {
                  setState(() {
                    _selectedPropertyId = value;
                  });
                },
                validator:
                    (value) =>
                        value == null ? 'Please select a property' : null,
              ),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Your Name'),
                validator: (value) => value!.isEmpty ? 'Enter your name' : null,
              ),
              TextFormField(
                controller: _passwordController,
                decoration: const InputDecoration(labelText: 'Password'),
                obscureText: true,
                validator:
                    (value) => value!.isEmpty ? 'Enter your password' : null,
              ),
              TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => ForgotPasswordScreen()),
                  );
                },
                child: Text('Forgot Password?'),
              ),

              const SizedBox(height: 20),
              _loading
                  ? const CircularProgressIndicator()
                  : ElevatedButton(
                    onPressed: _loginTenant,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                    ),
                    child: const Text('Login'),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
