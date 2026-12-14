import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:wastech_field/repository/user_repository.dart';
import 'package:wastech_field/screens/auth/forgot_password_screen.dart';
import 'package:wastech_field/screens/shell_for.dart';
import 'package:wastech_field/state/session_controller.dart';
import 'package:wastech_field/theme/app_theme.dart';
import 'package:wastech_field/utils/toast.dart';
import 'package:wastech_field/widgets/common.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _showPassword = false;
  _DemoAccount? _demoAccount;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final username = _username.text.trim();
    final password = _password.text.trim();
    setState(() => _busy = true);
    final user = await UserRepository().login(username, password);
    if (!mounted) return;
    setState(() => _busy = false);
    if (user == null) {
      showToast(context, 'Wrong password');
      return;
    }
    await context.read<SessionController>().setUser(user);
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => shellFor(user)),
      (_) => false,
    );
  }

  Future<void> _forgot() async {
    final changed = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const ForgotPasswordScreen()),
    );
    if (changed == true && mounted) showToast(context, 'Password updated');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 840;
          if (wide) return _WideLogin(form: _form(context));
          return _PhoneLogin(header: _header(context), form: _form(context));
        },
      ),
    );
  }

  Widget _header(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const AppLogo(size: 56),
        const SizedBox(height: 20),
        Semantics(
          header: true,
          child: Text(
            'Wastech',
            style: styles.headlineMedium?.copyWith(
              color: AppColors.ink,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
              height: 1.15,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Log in to view your shift and assigned work.',
          style: styles.bodyLarge?.copyWith(
            color: AppColors.muted,
            height: 1.4,
          ),
        ),
      ],
    );
  }

  Widget _form(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: AutofillGroup(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _username,
                      enabled: !_busy,
                      autofillHints: const [AutofillHints.username],
                      textInputAction: TextInputAction.next,
                      autocorrect: false,
                      enableSuggestions: false,
                      textCapitalization: TextCapitalization.none,
                      decoration: const InputDecoration(
                        labelText: 'Username',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Enter your username';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _password,
                      enabled: !_busy,
                      obscureText: !_showPassword,
                      autofillHints: const [AutofillHints.password],
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) {
                        if (!_busy) _login();
                      },
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_outline_rounded),
                        suffixIcon: IconButton(
                          tooltip: _showPassword
                              ? 'Hide password'
                              : 'Show password',
                          onPressed: _busy
                              ? null
                              : () => setState(
                                  () => _showPassword = !_showPassword,
                                ),
                          icon: Icon(
                            _showPassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Enter your password';
                        }
                        return null;
                      },
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: _busy ? null : _forgot,
                        child: const Text('Forgot password'),
                      ),
                    ),
                    const Divider(height: 20),
                    Text(
                      'Demo login',
                      style: styles.titleSmall?.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Choose Supervisor or Handler. Password is 1234.',
                      style: styles.bodySmall?.copyWith(
                        color: AppColors.muted,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<_DemoAccount>(
                      key: const Key('demo-account'),
                      isExpanded: true,
                      initialValue: _demoAccount,
                      hint: const Text('Choose account'),
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.badge_outlined),
                        floatingLabelBehavior: FloatingLabelBehavior.never,
                        contentPadding: EdgeInsets.fromLTRB(12, 14, 12, 14),
                      ),
                      items: [
                        for (final account in _demoAccounts)
                          DropdownMenuItem(
                            value: account,
                            child: Text(
                              '${account.name} · ${account.role}',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: _busy
                          ? null
                          : (account) {
                              if (account == null) return;
                              setState(() {
                                _demoAccount = account;
                                _username.text = account.username;
                                _password.text = account.password;
                              });
                            },
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _busy ? null : _login,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        disabledBackgroundColor: colors.primary,
                        disabledForegroundColor: colors.onPrimary,
                      ),
                      child: _busy
                          ? SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: colors.onPrimary,
                              ),
                            )
                          : const Text('Login'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PhoneLogin extends StatelessWidget {
  const _PhoneLogin({required this.header, required this.form});

  final Widget header;
  final Widget form;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, 28, 20, 24 + bottom),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: math.max(0, constraints.maxHeight - 52 - bottom),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [header, const SizedBox(height: 28), form],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _WideLogin extends StatelessWidget {
  const _WideLogin({required this.form});

  final Widget form;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Expanded(flex: 5, child: _BrandPanel()),
        Expanded(
          flex: 6,
          child: ColoredBox(
            color: AppColors.canvas,
            child: SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final bottom = MediaQuery.viewInsetsOf(context).bottom;
                  return SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(40, 40, 40, 40 + bottom),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: math.max(
                          0,
                          constraints.maxHeight - 80 - bottom,
                        ),
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 420),
                          child: form,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return ColoredBox(
      color: AppColors.primary,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(40, 48, 40, 40),
          child: LayoutBuilder(
            builder: (context, constraints) {
              return Align(
                alignment: Alignment.centerLeft,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: math.min(420, constraints.maxWidth),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: const Padding(
                          padding: EdgeInsets.all(8),
                          child: AppLogo(size: 56),
                        ),
                      ),
                      const SizedBox(height: 28),
                      Text(
                        'Wastech',
                        style: styles.headlineMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Shift, routes, and bin work in one place.',
                        style: styles.bodyLarge?.copyWith(
                          color: Colors.white.withValues(alpha: 0.88),
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 28),
                      const _BrandPoint(
                        icon: Icons.schedule_rounded,
                        label: 'Shift status and attendance',
                      ),
                      const SizedBox(height: 12),
                      const _BrandPoint(
                        icon: Icons.route_rounded,
                        label: 'Assigned routes',
                      ),
                      const SizedBox(height: 12),
                      const _BrandPoint(
                        icon: Icons.fact_check_outlined,
                        label: 'Inspections and weight entries',
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _BrandPoint extends StatelessWidget {
  const _BrandPoint({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Colors.white, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Colors.white.withValues(alpha: 0.92),
              height: 1.35,
            ),
          ),
        ),
      ],
    );
  }
}

class _DemoAccount {
  const _DemoAccount({
    required this.role,
    required this.name,
    required this.username,
    required this.password,
  });

  final String role;
  final String name;
  final String username;
  final String password;
}

/// Demo logins: one Supervisor and both Handlers.
const _demoAccounts = [
  _DemoAccount(
    role: 'Supervisor',
    name: 'Ravi Kumar',
    username: 'supervisor',
    password: '1234',
  ),
  _DemoAccount(
    role: 'Handler',
    name: 'Anil Reddy',
    username: 'handler3',
    password: '1234',
  ),
  _DemoAccount(
    role: 'Handler',
    name: 'Suresh Patel',
    username: 'handler1',
    password: '1234',
  ),
];
