import 'package:flutter/material.dart';
import '../services/api_sevices.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  _ForgotPasswordScreenState createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _emailCtrl = TextEditingController();
  bool _loading = false;

  Future<void> _sendLink() async {
    setState(() => _loading = true);
    final success = await ApiService.forgotPassword(_emailCtrl.text.trim());
    setState(() => _loading = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Reset link sent! Check your email.'
              : 'Failed to send email.',
        ),
      ),
    );
    if (success) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext ctx) => Scaffold(
    appBar: AppBar(title: Text('Forgot Password')),
    body: Padding(
      padding: EdgeInsets.all(16),
      child: Column(
        children: [
          TextField(
            controller: _emailCtrl,
            decoration: InputDecoration(labelText: 'Your Email'),
            keyboardType: TextInputType.emailAddress,
          ),
          SizedBox(height: 20),
          _loading
              ? CircularProgressIndicator()
              : ElevatedButton(
                onPressed: _sendLink,
                child: Text('Send Reset Link'),
              ),
        ],
      ),
    ),
  );
}
