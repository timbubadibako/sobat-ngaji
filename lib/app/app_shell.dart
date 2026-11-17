import 'dart:ui';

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
  if (location.startsWith('/home')) return 0;
  if (location.startsWith('/mushaf')) return 1;
  if (location.startsWith('/practice') ||
      location.startsWith('/recording') ||
      location.startsWith('/evaluation')) {
    return 2;
  }
  if (location.startsWith('/insight')) return 3;
  if (location.startsWith('/profile')) return 4;
  return 0;
}

const _routes = ['/home', '/mushaf', '/practice', '/insight', '/profile'];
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
    label: 'Latihan',
    icon: Icons.track_changes_outlined,
    selectedIcon: Icons.track_changes_rounded,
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
        20,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(36),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: Container(
                height: 64,
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(36),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.95),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF0F172A).withValues(alpha: 0.08),
                      blurRadius: 28,
                      offset: const Offset(0, 10),
                    ),
                    BoxShadow(
                      color: const Color(0xFF1A56FF).withValues(alpha: 0.06),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    for (var index = 0; index < _items.length; index++)
                      _ExpandablePillNavItem(
                        item: _items[index],
                        selected: selectedIndex == index,
                        onTap: () => onSelected(index),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ExpandablePillNavItem extends StatelessWidget {
  const _ExpandablePillNavItem({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final _NavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    const animDuration = Duration(milliseconds: 320);
    const animCurve = Curves.easeOutCubic;

    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: Tooltip(
        message: item.label,
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: AnimatedContainer(
            duration: reduceMotion ? Duration.zero : animDuration,
            curve: animCurve,
            height: 48,
            padding: EdgeInsets.symmetric(
              horizontal: selected ? 12 : 8,
            ),
            decoration: BoxDecoration(
              color: selected ? const Color(0xFF1A56FF) : Colors.transparent,
              borderRadius: BorderRadius.circular(24),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: const Color(0xFF1A56FF).withValues(alpha: 0.35),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(
                  selected ? item.selectedIcon : item.icon,
                  size: 20,
                  color: selected
                      ? Colors.white
                      : const Color(0xFF0F172A).withValues(alpha: 0.45),
                ),
                ClipRect(
                  child: AnimatedSize(
                    duration: reduceMotion ? Duration.zero : animDuration,
                    curve: animCurve,
                    alignment: Alignment.centerLeft,
                    child: SizedBox(
                      width: selected ? null : 0,
                      child: selected
                          ? Padding(
                              padding: const EdgeInsets.only(left: 6),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  item.label,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.2,
                                  ),
                                  maxLines: 1,
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ),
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
