import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

class TenantRegister extends StatefulWidget {
  const TenantRegister({super.key});

  @override
  State<TenantRegister> createState() => _TenantRegisterState();
}

class _TenantRegisterState extends State<TenantRegister> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _roomController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _isLoading = false;

  // List of properties fetched from backend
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

        if (!mounted) return; // ✅ ADD THIS LINE

        setState(() {
          _properties = List<Map<String, dynamic>>.from(
            data['properties'].map(
              (item) => {'id': item['id'], 'name': item['name']},
            ),
          );
        });
        print('Fetched properties: $_properties');
      } else {
        if (!mounted) return; // ✅ ADD THIS TOO
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to load properties')),
        );
      }
    } catch (e) {
      if (!mounted) return; // ✅ AND HERE
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error fetching properties: $e')));
    }
  }

  Future<void> registerTenant() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    final url = Uri.parse('http://10.0.2.2:5000/api/auth/register-tenant');
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: json.encode({
        "name": _nameController.text.trim(),
        "room_number": _roomController.text.trim(),
        "property_id": _selectedPropertyId,
        "phone": _phoneController.text.trim(),
        "password": _passwordController.text.trim(),
      }),
    );

    setState(() {
      _isLoading = false;
    });

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      if (data['success']) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tenant registered successfully!')),
        );
        Navigator.pop(context); // Go back to welcome/login screen
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(data['message'] ?? 'Registration failed.')),
        );
      }
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Server error. Please try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Tenant Registration'),
        backgroundColor: Colors.green,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Full Name'),
                validator:
                    (value) => value!.isEmpty ? 'Please enter your name' : null,
              ),
              TextFormField(
                controller: _roomController,
                decoration: const InputDecoration(labelText: 'Room Number'),
                validator:
                    (value) =>
                        value!.isEmpty ? 'Please enter your room number' : null,
              ),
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
                controller: _phoneController,
                decoration: const InputDecoration(labelText: 'Phone Number'),
                keyboardType: TextInputType.phone,
                validator:
                    (value) =>
                        value!.isEmpty ? 'Please enter a phone number' : null,
              ),
              TextFormField(
                controller: _passwordController,
                decoration: const InputDecoration(labelText: 'Password'),
                obscureText: true,
                validator:
                    (value) =>
                        value!.length < 6
                            ? 'Minimum 6 characters required'
                            : null,
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _isLoading ? null : registerTenant,
                style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                child:
                    _isLoading
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text('Register'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
