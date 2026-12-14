import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:wastech_field/repository/user_repository.dart';
import 'package:wastech_field/screens/shared/change_password_screen.dart';
import 'package:wastech_field/services/photo_store.dart';
import 'package:wastech_field/state/session_controller.dart';
import 'package:wastech_field/utils/toast.dart';
import 'package:wastech_field/widgets/common.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final TextEditingController _name;
  late final TextEditingController _code;
  late final TextEditingController _designation;
  late final TextEditingController _username;
  late final TextEditingController _mobile;
  late final TextEditingController _details;
  String? _photoPath;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    final user = context.read<SessionController>().user!;
    _name = TextEditingController(text: user.name);
    _code = TextEditingController(text: user.employeeCode);
    _designation = TextEditingController(text: user.designation);
    _username = TextEditingController(text: user.username);
    _mobile = TextEditingController(text: user.mobile);
    _details = TextEditingController(text: user.details ?? '');
    _photoPath = user.photoPath;
  }

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    _designation.dispose();
    _username.dispose();
    _mobile.dispose();
    _details.dispose();
    super.dispose();
  }

  Future<void> _pick(ImageSource source) async {
    final shot = await PhotoStore.pick(source);
    if (!mounted) return;
    if (shot.path != null) {
      setState(() => _photoPath = shot.path);
      return;
    }
    if (shot.unavailable) {
      showToast(context, 'Camera unavailable. Choose a photo.');
    }
  }

  Future<void> _save() async {
    final session = context.read<SessionController>();
    final user = session.user;
    if (user == null) return;
    if (_name.text.trim().isEmpty || _username.text.trim().isEmpty) {
      showToast(context, 'Name and username are required');
      return;
    }
    setState(() => _busy = true);
    final updated = user.copyWith(
      name: _name.text.trim(),
      employeeCode: _code.text.trim(),
      designation: _designation.text.trim(),
      username: _username.text.trim(),
      mobile: _mobile.text.trim(),
      details: _details.text.trim(),
      photoPath: _photoPath,
      clearPhoto: _photoPath == null,
    );
    try {
      await UserRepository().update(updated);
    } on UsernameTaken {
      if (mounted) {
        setState(() => _busy = false);
        showToast(context, 'Username already exists');
      }
      return;
    }
    if (!mounted) return;
    session.updateUser(updated);
    setState(() => _busy = false);
    showToast(context, 'Profile saved');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(child: AvatarPhoto(path: _photoPath, radius: 42)),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              TextButton(
                onPressed: () => _pick(ImageSource.camera),
                child: const Text('Camera'),
              ),
              TextButton(
                onPressed: () => _pick(ImageSource.gallery),
                child: const Text('Gallery'),
              ),
            ],
          ),
          TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Name'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _code,
            decoration: const InputDecoration(labelText: 'Employee code'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _designation,
            decoration: const InputDecoration(labelText: 'Designation'),
          ),
          const SizedBox(height: 12),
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
          const SizedBox(height: 12),
          TextField(
            controller: _details,
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(labelText: 'Details'),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _busy ? null : _save,
            child: const Text('Save'),
          ),
          TextButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ChangePasswordScreen()),
              );
            },
            child: const Text('Change Password'),
          ),
        ],
      ),
    );
  }
}
