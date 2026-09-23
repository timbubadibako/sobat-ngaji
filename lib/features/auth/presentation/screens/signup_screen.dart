import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/theme.dart';
import '../controllers/auth_controller.dart';
import '../widgets/auth_form_widgets.dart';
import '../widgets/auth_scaffold.dart';

class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key});

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirmation = true;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authControllerProvider);
    final isLoading = authState.isLoading;

    return AuthScaffold(
      title: 'Buat akun latihan',
      subtitle: 'Simpan progres latihan dan rekomendasi AI personal.',
      child: AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Mulai latihan',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
                decoration: const InputDecoration(
                  labelText: 'Nama',
                  hintText: 'Nama panggilan',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
                validator: _requiredName,
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                autocorrect: false,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  hintText: 'nama@email.com',
                  prefixIcon: Icon(Icons.mail_outline_rounded),
                ),
                validator: _requiredEmail,
              ),
              const SizedBox(height: AppSpacing.sm),
              AuthPasswordField(
                controller: _passwordController,
                obscureText: _obscurePassword,
                onToggleVisibility: () => setState(() {
                  _obscurePassword = !_obscurePassword;
                }),
                validator: _requiredPassword,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.newPassword],
              ),
              const SizedBox(height: AppSpacing.sm),
              AuthPasswordField(
                controller: _confirmPasswordController,
                obscureText: _obscureConfirmation,
                onToggleVisibility: () => setState(() {
                  _obscureConfirmation = !_obscureConfirmation;
                }),
                validator: _confirmPassword,
                label: 'Konfirmasi password',
                hintText: 'Ulangi password',
                autofillHints: const [AutofillHints.newPassword],
                onFieldSubmitted: (_) => isLoading ? null : _submit(),
              ),
              if (authState.hasError) ...[
                const SizedBox(height: AppSpacing.sm),
                AuthErrorBanner(
                  error: authState.error,
                  fallback: 'Pendaftaran belum berhasil. Coba lagi.',
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              AuthPrimaryButton(
                label: 'Buat akun',
                isLoading: isLoading,
                onPressed: _submit,
              ),
              const SizedBox(height: AppSpacing.xs),
              TextButton(
                onPressed: isLoading ? null : () => context.go('/login'),
                child: const Text('Sudah punya akun? Masuk'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String? _requiredName(String? value) {
    if ((value ?? '').trim().length < 2) {
      return 'Nama minimal 2 karakter.';
    }
    return null;
  }

  String? _requiredEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) {
      return 'Email wajib diisi.';
    }
    if (!email.contains('@')) {
      return 'Email belum valid.';
    }
    return null;
  }

  String? _requiredPassword(String? value) {
    if ((value ?? '').length < 6) {
      return 'Password minimal 6 karakter.';
    }
    return null;
  }

  String? _confirmPassword(String? value) {
    if (value != _passwordController.text) {
      return 'Konfirmasi password belum sama.';
    }
    return null;
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    await ref
        .read(authControllerProvider.notifier)
        .signUp(
          name: _nameController.text,
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
  }
}
