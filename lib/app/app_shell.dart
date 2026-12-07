import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/recording/domain/entities/recording_state.dart';
import '../features/recording/presentation/controllers/recording_controller.dart';
import 'theme.dart';


class AppShell extends ConsumerWidget {
  const AppShell({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = GoRouterState.of(context).uri.path;
    final selectedIndex = _resolveNavIndex(location);

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: Stack(
        children: [
          Positioned.fill(
            child: _SwipeTabBody(
              selectedIndex: selectedIndex,
              onSelected: (index) => _selectRoute(context, ref, index),
              child: child,
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _FloatingPillNav(
              selectedIndex: selectedIndex,
              onSelected: (index) => _selectRoute(context, ref, index),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _selectRoute(
    BuildContext context,
    WidgetRef ref,
    int index,
  ) async {
    final recording = ref.read(recordingControllerProvider);
    if (recording.status == RecordingStatus.uploading ||
        recording.status == RecordingStatus.processing) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Tunggu sampai pemrosesan bacaan selesai.'),
        ),
      );
      return;
    }
    if (recording.status == RecordingStatus.recording ||
        recording.status == RecordingStatus.paused) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Batalkan rekaman?'),
          content: const Text('Rekaman saat ini akan dihapus.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Lanjut merekam'),
            ),
            FilledButton.tonal(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Batalkan rekaman'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
      await ref.read(recordingControllerProvider.notifier).cancel();
    }
    if (context.mounted) context.go(_routes[index]);
  }
}

int _resolveNavIndex(String location) {
  if (location.startsWith('/home') ||
      location.startsWith('/practice') ||
      location.startsWith('/recording') ||
      location.startsWith('/evaluation')) {
    return 0;
  }
  if (location.startsWith('/mushaf')) return 1;
  if (location.startsWith('/insight')) return 2;
  if (location.startsWith('/profile')) return 3;
  return 0;
}

const _routes = ['/home', '/mushaf', '/insight', '/profile'];
const _horizontalSwipeMinDistance = 72.0;
const _horizontalSwipeMinVelocity = 360.0;

class _SwipeTabBody extends StatefulWidget {
  const _SwipeTabBody({
    required this.selectedIndex,
    required this.onSelected,
    required this.child,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final Widget child;

  @override
  State<_SwipeTabBody> createState() => _SwipeTabBodyState();
}

class _SwipeTabBodyState extends State<_SwipeTabBody> {
  double _dragDistance = 0;

  @override
  Widget build(BuildContext context) {
    if (!_canSwipeTabs(context)) {
      return widget.child;
    }

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: (_) => _dragDistance = 0,
      onHorizontalDragUpdate: (details) {
        _dragDistance += details.delta.dx;
      },
      onHorizontalDragEnd: (details) {
        final velocity = details.primaryVelocity ?? 0;
        if (_dragDistance.abs() < _horizontalSwipeMinDistance &&
            velocity.abs() < _horizontalSwipeMinVelocity) {
          return;
        }

        final direction = _dragDistance < 0 || velocity < 0 ? 1 : -1;
        final nextIndex = (widget.selectedIndex + direction).clamp(
          0,
          _routes.length - 1,
        );

        if (nextIndex != widget.selectedIndex) {
          widget.onSelected(nextIndex);
        }
      },
      child: widget.child,
    );
  }

  bool _canSwipeTabs(BuildContext context) {
    // Disable horizontal tab swipe gestures completely so cards and sliders
    // on Home/Mushaf have full priority without navigation conflicts.
    return false;
  }
}

const _items = [
  _NavItem(
    label: 'Home',
    icon: Icons.home_outlined,
    selectedIcon: Icons.home_rounded,
  ),
  _NavItem(
    label: 'Mushaf',
    icon: Icons.menu_book_outlined,
    selectedIcon: Icons.menu_book_rounded,
  ),
  _NavItem(
    label: 'Insight',
    icon: Icons.insights_outlined,
    selectedIcon: Icons.insights_rounded,
  ),
  _NavItem(
    label: 'Profile',
    icon: Icons.person_outline,
    selectedIcon: Icons.person_rounded,
  ),
];

class _FloatingPillNav extends StatelessWidget {
  const _FloatingPillNav({
    required this.selectedIndex,
    required this.onSelected,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        0,
        AppSpacing.md,
        18,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Container(
            height: 64,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(AppRadius.pill),
              border: Border.all(
                color: const Color(0xFFE2E8F0),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.08),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
                BoxShadow(
                  color: const Color(0xFF1A56FF).withValues(alpha: 0.05),
                  blurRadius: 12,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Stack(
              children: [
                // Sliding Pill Indicator (Meluncur Pelan & Elegan via AnimatedAlign Matrix)
                AnimatedAlign(
                  alignment: Alignment(
                    -1.0 + (selectedIndex.clamp(0, _items.length - 1) * (2.0 / (_items.length - 1))),
                    0.0,
                  ),
                  duration: const Duration(milliseconds: 460),
                  curve: Curves.easeOutCubic,
                  child: FractionallySizedBox(
                    widthFactor: 1.0 / _items.length,
                    heightFactor: 1.0,
                    child: Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF1A56FF),
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF1A56FF).withValues(alpha: 0.35),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // 4 Tab Slot (Expanded) di atas Sliding Indicator
                Row(
                  children: [
                    for (var index = 0; index < _items.length; index++)
                      Expanded(
                        child: _PillNavSlot(
                          item: _items[index],
                          selected: selectedIndex == index,
                          onTap: () => onSelected(index),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PillNavSlot extends StatelessWidget {
  const _PillNavSlot({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final _NavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: Tooltip(
        message: item.label,
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Container(
            color: Colors.transparent,
            height: double.infinity,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(
                  selected ? item.selectedIcon : item.icon,
                  size: 20,
                  color: selected
                      ? Colors.white
                      : const Color(0xFF64748B),
                ),
                AnimatedCrossFade(
                  duration: const Duration(milliseconds: 320),
                  crossFadeState: selected
                      ? CrossFadeState.showFirst
                      : CrossFadeState.showSecond,
                  firstChild: Padding(
                    padding: const EdgeInsets.only(left: 5),
                    child: Text(
                      item.label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  secondChild: const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}
