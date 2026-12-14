import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wastech_field/repository/user_repository.dart';
import 'package:wastech_field/state/session_controller.dart';
import 'package:wastech_field/utils/toast.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _old = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _old.dispose();
    _next.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final session = context.read<SessionController>();
    final user = session.user;
    if (user == null) return;
    if (_old.text.trim() != user.password) {
      showToast(context, 'Wrong password');
      return;
    }
    final next = _next.text.trim();
    if (next.isEmpty) {
      showToast(context, 'Enter a new password');
      return;
    }
    if (next != _confirm.text.trim()) {
      showToast(context, 'Passwords do not match');
      return;
    }
    setState(() => _busy = true);
    await UserRepository().updatePassword(user.id, next);
    if (!mounted) return;
    session.updateUser(user.copyWith(password: next));
    setState(() => _busy = false);
    showToast(context, 'Password updated');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Change Password')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: _old,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Old password'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _next,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'New password'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _confirm,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Confirm password'),
          ),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: _busy ? null : _save,
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
