import 'package:flutter/material.dart';

import '../../../../app/theme.dart';

/// Retry recording or continue to Insight.
class RetryNextActions extends StatelessWidget {
  const RetryNextActions({
    required this.onRetry,
    required this.onNext,
    required this.nextLabel,
    required this.nextIcon,
    super.key,
  });

  final VoidCallback onRetry;
  final VoidCallback? onNext;
  final String nextLabel;
  final IconData nextIcon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: FilledButton.tonalIcon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Ulangi ayat'),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: FilledButton.icon(
            onPressed: onNext,
            icon: Icon(nextIcon),
            label: Text(nextLabel),
          ),
        ),
      ],
    );
  }
}
