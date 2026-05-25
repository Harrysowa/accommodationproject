import 'package:flutter/material.dart';
import 'landlord_home.dart';
import '../services/api_sevices.dart'; // Adjust this path based on your folder structure
import 'ForgotPasswordScreen.dart';

class LandlordLogin extends StatefulWidget {
  const LandlordLogin({super.key});

  @override
  State<LandlordLogin> createState() => _LandlordLoginState();
}

class _LandlordLoginState extends State<LandlordLogin> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _propertyNameController = TextEditingController();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  bool _loading = false;

  Future<void> _loginLandlord() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _loading = true;
    });

    final result = await ApiService.loginLandlord(
      propertyName: _propertyNameController.text,
      name: _nameController.text,
      password: _passwordController.text,
    );

    setState(() {
      _loading = false;
    });
    print('Login result: $result');

    if (result['success']) {
      final landlordData = result['data'];
      print('Landlord data: $landlordData');
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder:
              (_) => LandlordHome(
                landlordId: landlordData['landlord_id'],
                propertyId: landlordData['property_id'],
                propertyName: null,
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
      appBar: AppBar(title: const Text('Landlord Login')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _propertyNameController,
                decoration: const InputDecoration(labelText: 'Property Name'),
                validator:
                    (value) => value!.isEmpty ? 'Enter property name' : null,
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
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder:
                            (_) => ForgotPasswordScreen(), // create this screen
                      ),
                    );
                  },
                  child: const Text('Forgot Password?'),
                ),
              ),
              const SizedBox(height: 20),
              _loading
                  ? const CircularProgressIndicator()
                  : ElevatedButton(
                    onPressed: _loginLandlord,
                    child: const Text('Login'),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
