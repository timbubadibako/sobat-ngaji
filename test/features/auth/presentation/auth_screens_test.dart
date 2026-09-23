import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sobat_ngaji/app/theme.dart';
import 'package:sobat_ngaji/features/auth/domain/entities/auth_session.dart';
import 'package:sobat_ngaji/features/auth/presentation/controllers/auth_controller.dart';
import 'package:sobat_ngaji/features/auth/presentation/screens/login_screen.dart';
import 'package:sobat_ngaji/features/auth/presentation/screens/signup_screen.dart';

void main() {
  testWidgets('Login renders polished form and validates credentials', (
    tester,
  ) async {
    await _pumpAuthScreen(tester, const LoginScreen());

    expect(find.text('Masuk ke Sobat Ngaji'), findsOneWidget);
    expect(find.text('Masuk ke akun'), findsOneWidget);
    expect(find.byIcon(Icons.mail_outline_rounded), findsOneWidget);
    expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);

    await tester.tap(find.byIcon(Icons.visibility_outlined));
    await tester.pump();
    expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, 'email-salah');
    await tester.enterText(find.byType(TextFormField).last, '123');
    await tester.tap(find.text('Masuk').last);
    await tester.pump();

    expect(find.text('Email belum valid.'), findsOneWidget);
    expect(find.text('Password minimal 6 karakter.'), findsOneWidget);
  });

  testWidgets('Signup requires matching password confirmation', (tester) async {
    await _pumpAuthScreen(tester, const SignupScreen());

    expect(find.text('Buat akun latihan'), findsOneWidget);
    expect(find.text('Mulai latihan'), findsOneWidget);
    expect(find.text('Konfirmasi password'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'Ahmad');
    await tester.enterText(fields.at(1), 'ahmad@sobat.ngaji');
    await tester.enterText(fields.at(2), 'password');
    await tester.enterText(fields.at(3), 'berbeda');
    await tester.ensureVisible(find.text('Buat akun'));
    await tester.tap(find.text('Buat akun'));
    await tester.pump();

    expect(find.text('Konfirmasi password belum sama.'), findsOneWidget);
  });
}

Future<void> _pumpAuthScreen(WidgetTester tester, Widget screen) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [authControllerProvider.overrideWith(_TestAuthController.new)],
      child: MaterialApp(theme: buildAppTheme(), home: screen),
    ),
  );
  await tester.pumpAndSettle();
}

class _TestAuthController extends AuthController {
  @override
  Future<AuthSession?> build() async => null;
}
