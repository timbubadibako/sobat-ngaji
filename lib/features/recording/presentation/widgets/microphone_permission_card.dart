import 'package:flutter/material.dart';

import '../../../../app/theme.dart';
import '../../../../shared/widgets/app_card.dart';

/// Permission failure card with actionable copy.
class MicrophonePermissionCard extends StatelessWidget {
  const MicrophonePermissionCard({
    required this.onOpenSettings,
    this.message,
    super.key,
  });

  final String? message;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.surfaceMuted,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.mic_off_outlined, color: AppColors.warning),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  message ??
                      'Izin mikrofon belum aktif. Aktifkan untuk mulai merekam.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          FilledButton.tonalIcon(
            onPressed: onOpenSettings,
            icon: const Icon(Icons.settings_outlined),
            label: const Text('Buka pengaturan'),
          ),
        ],
      ),
    );
  }
}
