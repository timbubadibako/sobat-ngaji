import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme.dart';
import '../../../../features/auth/presentation/controllers/auth_controller.dart';
import '../../../../shared/widgets/aqua_screen_scaffold.dart';
import '../../../../shared/widgets/app_card.dart';
import '../../../../shared/widgets/shimmer_skeleton.dart';
import '../../../../shared/widgets/state_views.dart';
import '../../../../shared/widgets/smooth_content_transition.dart';
import '../controllers/profile_controller.dart';
import '../widgets/achievement_card.dart';
import '../widgets/learning_summary_card.dart';
import '../widgets/logout_button.dart';
import '../widgets/preference_row.dart';
import '../widgets/profile_header.dart';

/// Profile screen with lightweight identity, summary, preferences, and logout.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileState = ref.watch(profileControllerProvider);
    final user = ref.watch(authControllerProvider).valueOrNull?.user;

    return AquaScreenScaffold(
      child: SmoothContentTransition(
        child: profileState.when(
          loading: () => const _ProfileSkeleton(),
          error: (error, _) => ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.navClearance,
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
          data: (profile) => ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.navClearance,
            ),
            children: [
              Text(
                'Profile',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                'Identitas dan pengaturan belajar.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: AppSpacing.md),
              ProfileHeader(user: user, profile: profile),
              const SizedBox(height: AppSpacing.md),
              LearningSummaryCard(profile: profile),
              const SizedBox(height: AppSpacing.md),
              Text('Pengaturan', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: AppSpacing.xs),
              for (final preference in profile.preferences)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.xs),
                  child: PreferenceRow(preference: preference),
                ),
              const SizedBox(height: AppSpacing.md),
              AchievementCard(text: profile.achievement),
              const SizedBox(height: AppSpacing.md),
              LogoutButton(
                onLogout: () =>
                    ref.read(authControllerProvider.notifier).logout(),
              ),
            ],
          ),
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
          AppSpacing.navClearance,
        ),
        children: const [
          SkeletonBox(width: 116, height: 30, radius: AppRadius.medium),
          SizedBox(height: AppSpacing.xs),
          SkeletonBox(width: 214),
          SizedBox(height: AppSpacing.md),
          _ProfileHeaderSkeleton(),
          SizedBox(height: AppSpacing.md),
          _ProfileBlockSkeleton(height: 116),
          SizedBox(height: AppSpacing.md),
          SkeletonBox(width: 116, height: 24, radius: AppRadius.medium),
          SizedBox(height: AppSpacing.xs),
          _ProfileBlockSkeleton(height: 58),
          SizedBox(height: AppSpacing.xs),
          _ProfileBlockSkeleton(height: 58),
          SizedBox(height: AppSpacing.xs),
          _ProfileBlockSkeleton(height: 58),
          SizedBox(height: AppSpacing.md),
          _ProfileBlockSkeleton(height: 92),
        ],
      ),
    );
  }
}

class _ProfileHeaderSkeleton extends StatelessWidget {
  const _ProfileHeaderSkeleton();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      borderColor: AppColors.line,
      elevation: AppElevation.level1,
      shadowColor: AppColors.ink.withValues(alpha: 0.08),
      child: Column(
        children: const [
          Row(
            children: [
              SkeletonBox(width: 72, height: 72, radius: AppRadius.hero),
              SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SkeletonBox(width: 136, height: 22),
                    SizedBox(height: AppSpacing.xs),
                    SkeletonBox(width: 178),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: SkeletonBox(height: 60, radius: AppRadius.medium),
              ),
              SizedBox(width: AppSpacing.xs),
              Expanded(
                child: SkeletonBox(height: 60, radius: AppRadius.medium),
              ),
              SizedBox(width: AppSpacing.xs),
              Expanded(
                child: SkeletonBox(height: 60, radius: AppRadius.medium),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProfileBlockSkeleton extends StatelessWidget {
  const _ProfileBlockSkeleton({required this.height});

  final double height;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      borderColor: AppColors.line,
      elevation: AppElevation.level1,
      shadowColor: AppColors.ink.withValues(alpha: 0.08),
      child: SizedBox(height: height),
    );
  }
}
