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
      title: 'Mulai Step Awalmu!',
      subtitle: 'Bikin akun sekarang buat track progres ngaji & dapetin feedback AI real-time.',
      child: AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 320),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                transitionBuilder: (child, animation) => FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.35),
                      end: Offset.zero,
                    ).animate(animation),
                    child: child,
                  ),
                ),
                child: Text(
                  'Bikin akun baru',
                  key: const ValueKey('title_bikin_akun_baru'),
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: AppColors.darkText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
                decoration: InputDecoration(
                  labelText: 'Nama',
                  labelStyle: const TextStyle(color: AppColors.mutedText),
                  hintText: 'Nama panggilan',
                  prefixIcon: const Icon(
                    Icons.person_outline_rounded,
                    color: AppColors.primary,
                  ),
                  fillColor: Colors.white.withValues(alpha: 0.60),
                  filled: true,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.medium),
                    borderSide: BorderSide(
                      color: Colors.white.withValues(alpha: 0.85),
                      width: 1.2,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.medium),
                    borderSide: const BorderSide(
                      color: AppColors.primary,
                      width: 1.5,
                    ),
                  ),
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
                decoration: InputDecoration(
                  labelText: 'Email',
                  labelStyle: const TextStyle(color: AppColors.mutedText),
                  hintText: 'nama@email.com',
                  prefixIcon: const Icon(
                    Icons.mail_outline_rounded,
                    color: AppColors.primary,
                  ),
                  fillColor: Colors.white.withValues(alpha: 0.60),
                  filled: true,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.medium),
                    borderSide: BorderSide(
                      color: Colors.white.withValues(alpha: 0.85),
                      width: 1.2,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppRadius.medium),
                    borderSide: const BorderSide(
                      color: AppColors.primary,
                      width: 1.5,
                    ),
                  ),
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
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  textStyle: const TextStyle(fontWeight: FontWeight.w700),
                ),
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
