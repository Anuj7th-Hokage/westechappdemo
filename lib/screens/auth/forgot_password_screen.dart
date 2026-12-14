import 'package:flutter/material.dart';
import 'package:wastech_field/repository/user_repository.dart';
import 'package:wastech_field/screens/auth/otp_screen.dart';
import 'package:wastech_field/utils/toast.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _username = TextEditingController();
  final _mobile = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _username.dispose();
    _mobile.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    final username = _username.text.trim();
    final mobile = _mobile.text.trim();
    if (username.isEmpty || mobile.isEmpty) {
      showToast(context, 'Enter username and mobile');
      return;
    }
    setState(() => _busy = true);
    final user = await UserRepository().matchUsernameMobile(username, mobile);
    if (!mounted) return;
    setState(() => _busy = false);
    if (user == null) {
      showToast(context, 'Username and mobile do not match');
      return;
    }
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => OtpScreen(userId: user.id)),
    );
    if (changed == true && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Forgot Password')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _username,
            decoration: const InputDecoration(labelText: 'Username'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _mobile,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Mobile'),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _busy ? null : _continue,
            child: const Text('Continue'),
          ),
        ],
      ),
    );
  }
}
