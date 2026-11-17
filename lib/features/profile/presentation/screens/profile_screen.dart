import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../features/auth/presentation/controllers/auth_controller.dart';
import '../../../../shared/widgets/aqua_screen_scaffold.dart';
import '../../../../shared/widgets/shimmer_skeleton.dart';
import '../../../../shared/widgets/smooth_content_transition.dart';
import '../../../../shared/widgets/state_views.dart';
import '../controllers/profile_controller.dart';
import '../../domain/entities/profile_summary.dart';
import '../widgets/achievement_card.dart';
import '../widgets/learning_summary_card.dart';
import '../widgets/logout_button.dart';
import '../widgets/preference_row.dart';
import '../widgets/profile_header.dart';

/// Profile screen with adaptive Neo-Glassy layout for mobile and tablet.
class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _staggerController;

  @override
  void initState() {
    super.initState();
    _staggerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..forward();
  }

  @override
  void dispose() {
    _staggerController.dispose();
    super.dispose();
  }

  Widget _staggeredItem({
    required double start,
    required double end,
    required Widget child,
    double slideY = 20.0,
    double slideX = 0.0,
  }) {
    return AnimatedBuilder(
      animation: _staggerController,
      builder: (context, _) {
        if (MediaQuery.disableAnimationsOf(context)) {
          return child;
        }

        final curve = CurvedAnimation(
          parent: _staggerController,
          curve: Interval(start, end, curve: Curves.easeOutQuart),
        );

        final opacity = curve.value.clamp(0.0, 1.0);
        final offsetY = slideY * (1.0 - curve.value);
        final offsetX = slideX * (1.0 - curve.value);

        return Opacity(
          opacity: opacity,
          child: Transform.translate(
            offset: Offset(offsetX, offsetY),
            child: child,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final profileState = ref.watch(profileControllerProvider);
    final user = ref.watch(authControllerProvider).valueOrNull?.user;
    final isWideTablet = MediaQuery.sizeOf(context).width >= 840;

    return AquaScreenScaffold(
      child: SmoothContentTransition(
        child: profileState.when(
          loading: () => const _ProfileSkeleton(),
          error: (error, _) => ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              400.0,
            ),
            children: [
              ErrorStateView(
                error: error,
                onRetry: () =>
                    ref.read(profileControllerProvider.notifier).refresh(),
              ),
              const SizedBox(height: AppSpacing.md),
              LogoutButton(
                onLogout: () =>
                    ref.read(authControllerProvider.notifier).logout(),
              ),
            ],
          ),
          data: (profile) {
            // Header Row: Profil Santri + Role Badge
            final headerWidget = _staggeredItem(
              start: 0.00,
              end: 0.35,
              slideY: -14.0,
              child: Padding(
                padding: const EdgeInsets.only(top: 4, bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Profil Santri',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                              letterSpacing: -0.5,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            'Identitas belajar & preferensi talaqqi pribadimu',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF64748B),
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFE2E8F0)),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF0F172A).withValues(alpha: 0.04),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.verified_user_rounded,
                            size: 13,
                            color: Color(0xFF1A56FF),
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Santri Aktif',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1A56FF),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );

            // Extended preferences with realistic dummy items matching prototype
            final allPreferences = [
              ...profile.preferences,
              const PreferenceItem(
                title: 'Standar Rasm Mushaf',
                value: 'Kemenag RI • Ayat Pojok 15 Baris',
                icon: 'language',
              ),
              const PreferenceItem(
                title: 'Qari Murattal Referensi',
                value: 'Syaikh Mishari Rashid • Tempo Sedang',
                icon: 'qari',
              ),
              const PreferenceItem(
                title: 'Model Inferensi ASR',
                value: 'On-Device Sherpa-ONNX • Offline Cepat',
                icon: 'model',
              ),
            ];

            // Left Column Modules (Identity, Target, Achievement)
            final leftColumnModules = [
              _staggeredItem(
                start: 0.15,
                end: 0.50,
                slideY: 18.0,
                child: ProfileHeader(user: user, profile: profile),
              ),
              const SizedBox(height: AppSpacing.md),
              _staggeredItem(
                start: 0.28,
                end: 0.65,
                slideY: 20.0,
                child: LearningSummaryCard(profile: profile),
              ),
              const SizedBox(height: AppSpacing.md),
              _staggeredItem(
                start: 0.40,
                end: 0.75,
                slideX: 14.0,
                slideY: 0.0,
                child: AchievementCard(text: profile.achievement),
              ),
            ];

            // Right Column Modules (Settings, Logout)
            final rightColumnModules = [
              _staggeredItem(
                start: 0.48,
                end: 0.82,
                slideY: 16.0,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(left: 2, bottom: 8),
                      child: Text(
                        'PREFERENSI TALAQQI & AUDIO AI',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF64748B),
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                    for (final preference in allPreferences)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: PreferenceRow(preference: preference),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              _staggeredItem(
                start: 0.58,
                end: 0.95,
                slideY: 18.0,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(left: 2, bottom: 8),
                      child: Text(
                        'SESI & KEAMANAN AKUN',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF64748B),
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                    LogoutButton(
                      onLogout: () =>
                          ref.read(authControllerProvider.notifier).logout(),
                    ),
                  ],
                ),
              ),
            ];

            return ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.md,
                AppSpacing.md,
                400.0, // Clearance for floating bottom dock
              ),
              children: [
                headerWidget,
                const SizedBox(height: AppSpacing.sm),

                if (isWideTablet)
                  // Tablet Landscape (>=840): 2-Column Balanced Grid
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: leftColumnModules,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: rightColumnModules,
                        ),
                      ),
                    ],
                  )
                else ...[
                  // Mobile (<840): Clean Single Column Sequence
                  ...leftColumnModules,
                  const SizedBox(height: AppSpacing.md),
                  ...rightColumnModules,
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ProfileSkeleton extends StatelessWidget {
  const _ProfileSkeleton();

  @override
  Widget build(BuildContext context) {
    return ShimmerSkeleton(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.md,
          AppSpacing.md,
          400.0,
        ),
        children: const [
          SkeletonBox(width: 140, height: 32, radius: AppRadius.medium),
          SizedBox(height: AppSpacing.xs),
          SkeletonBox(width: 214, height: 16),
          SizedBox(height: AppSpacing.md),
          SkeletonBox(height: 160, radius: 20),
          SizedBox(height: AppSpacing.md),
          SkeletonBox(height: 120, radius: 16),
          SizedBox(height: AppSpacing.md),
          SkeletonBox(height: 240, radius: 16),
        ],
      ),
    );
  }
}
