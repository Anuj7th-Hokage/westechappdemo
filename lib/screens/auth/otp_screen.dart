import 'package:flutter/material.dart';
import 'package:wastech_field/screens/auth/reset_password_screen.dart';
import 'package:wastech_field/utils/toast.dart';

class OtpScreen extends StatefulWidget {
  const OtpScreen({super.key, required this.userId});

  final int userId;

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final _otp = TextEditingController();

  @override
  void dispose() {
    _otp.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    if (_otp.text.trim() != '123456') {
      showToast(context, 'Invalid OTP');
      return;
    }
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ResetPasswordScreen(userId: widget.userId),
      ),
    );
    if (changed == true && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('OTP')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _otp,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'OTP'),
          ),
          const SizedBox(height: 8),
          const Text(
            'Demo OTP: 123456',
            style: TextStyle(color: Colors.black54),
          ),
          const SizedBox(height: 20),
          FilledButton(onPressed: _verify, child: const Text('Verify')),
        ],
      ),
    );
  }
}
