import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sobat_ngaji/features/auth/domain/entities/auth_session.dart';
import 'package:sobat_ngaji/features/auth/domain/entities/auth_tokens.dart';
import 'package:sobat_ngaji/features/auth/domain/entities/auth_user.dart';
import 'package:sobat_ngaji/features/auth/presentation/controllers/auth_controller.dart';
import 'package:sobat_ngaji/features/home/data/datasources/home_remote_data_source.dart';
import 'package:sobat_ngaji/features/home/data/repositories/home_repository_impl.dart';
import 'package:sobat_ngaji/features/home/presentation/screens/home_screen.dart';
import 'package:sobat_ngaji/shared/widgets/shimmer_skeleton.dart';

void main() {
  testWidgets('HomeScreen renders backend-shaped data and empty history', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authControllerProvider.overrideWith(_TestAuthController.new),
          homeRemoteDataSourceProvider.overrideWithValue(
            const MockHomeRemoteDataSource(),
          ),
        ],
        child: const MaterialApp(home: HomeScreen()),
      ),
    );

    await tester.pump();
    expect(find.byType(SkeletonBox), findsWidgets);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    await tester.pumpAndSettle();

    expect(find.text('Siap lanjut latihan hari ini?'), findsOneWidget);
    expect(find.text('CONTINUE LEARNING'), findsOneWidget);
    expect(find.text('Weekly Progress'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('Streak 4 hari')), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('Belum ada progres latihan minggu ini')),
      findsOneWidget,
    );
    expect(find.text('Data belum tersambung.'), findsNothing);
    expect(find.text('sesi'), findsNothing);
    expect(find.text('target'), findsNothing);
    expect(find.text('skor'), findsNothing);
    expect(find.text('57%'), findsNothing);

    await tester.drag(find.byType(ListView), const Offset(0, -420));
    await tester.pumpAndSettle();

    expect(find.text('Latihan Terakhir'), findsOneWidget);
    expect(find.textContaining('Belum ada latihan selesai'), findsOneWidget);
    expect(find.text('AI Insight'), findsOneWidget);
    semantics.dispose();
  });
}

class _TestAuthController extends AuthController {
  @override
  Future<AuthSession?> build() async {
    return const AuthSession(
      user: AuthUser(id: 'user_1', name: 'Alya', email: 'alya@example.com'),
      tokens: AuthTokens(accessToken: 'access', refreshToken: 'refresh'),
    );
  }
}
