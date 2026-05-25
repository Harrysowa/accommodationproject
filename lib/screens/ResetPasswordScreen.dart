import 'package:flutter/material.dart';
import '../services/api_sevices.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  _ResetPasswordScreenState createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _tokenCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _loading = false;

  Future<void> _reset() async {
    setState(() => _loading = true);
    final success = await ApiService.resetPassword(
      token: _tokenCtrl.text.trim(),
      newPassword: _passCtrl.text,
    );
    setState(() => _loading = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          success
              ? 'Password successfully reset!'
              : 'Reset failed. Token may be invalid or expired.',
        ),
      ),
    );
    if (success) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext ctx) => Scaffold(
    appBar: AppBar(title: Text('Reset Password')),
    body: Padding(
      padding: EdgeInsets.all(16),
      child: Column(
        children: [
          TextField(
            controller: _tokenCtrl,
            decoration: InputDecoration(labelText: 'Reset Token'),
          ),
          TextField(
            controller: _passCtrl,
            decoration: InputDecoration(labelText: 'New Password'),
            obscureText: true,
          ),
          SizedBox(height: 20),
          _loading
              ? CircularProgressIndicator()
              : ElevatedButton(
                onPressed: _reset,
                child: Text('Reset Password'),
              ),
        ],
      ),
    ),
  );
}
