import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/recording/domain/entities/recording_state.dart';
import '../features/recording/presentation/controllers/recording_controller.dart';
import 'theme.dart';

const _navBarColor = AppColors.navy;
const _navActiveColor = AppColors.aqua;
const _navMutedColor = AppColors.line;
const _navCenterStart = AppColors.cyan;
const _navCenterEnd = AppColors.aqua;

class AppShell extends ConsumerWidget {
  const AppShell({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedIndex = _selectedIndex(context);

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

  int _selectedIndex(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    if (location.startsWith('/recording') ||
        location.startsWith('/evaluation')) {
      return 2;
    }

    final index = _routes.indexWhere(location.startsWith);
    return index < 0 ? 0 : index;
  }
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
    final location = GoRouterState.of(context).uri.path;
    return _routes.contains(location);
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
    label: 'Practice',
    icon: Icons.mic_none_rounded,
    selectedIcon: Icons.mic_rounded,
    centerAction: true,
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
        AppSpacing.sm,
        0,
        AppSpacing.sm,
        AppSpacing.sm,
      ),
      child: Align(
        alignment: Alignment.bottomCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: SizedBox(
            height: 86,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.bottomCenter,
              children: [
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: PhysicalShape(
                    key: const ValueKey('floating-nav-shape'),
                    clipper: const _NavBarNotchClipper(),
                    color: _navBarColor,
                    elevation: 12,
                    shadowColor: AppColors.ink,
                    clipBehavior: Clip.antiAlias,
                    child: const SizedBox(height: 64),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                    ),
                    child: SizedBox(
                      height: 64,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          for (var index = 0; index < _items.length; index++)
                            Expanded(
                              child: _AnimatedPillNavItem(
                                item: _items[index],
                                selected: selectedIndex == index,
                                onTap: () => onSelected(index),
                              ),
                            ),
                        ],
                      ),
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

class _NavBarNotchClipper extends CustomClipper<Path> {
  const _NavBarNotchClipper();

  @override
  Path getClip(Size size) {
    const cornerRadius = 32.0;
    const notchRadius = 33.0;
    const shoulderStart = 50.0;
    const joinX = 28.5788;
    const joinY = 16.5;
    const transitionControlX = 4.0;
    const transitionControlY = 6.9282;
    const arcControlX = 5.8949;
    const arcControlY = 10.2102;
    const bottomControlX = 11.7898;
    final centerX = size.width / 2;

    return Path()
      ..moveTo(cornerRadius, 0)
      ..lineTo(centerX - shoulderStart, 0)
      ..cubicTo(
        centerX - 40,
        0,
        centerX - joinX - transitionControlX,
        joinY - transitionControlY,
        centerX - joinX,
        joinY,
      )
      ..cubicTo(
        centerX - joinX + arcControlX,
        joinY + arcControlY,
        centerX - bottomControlX,
        notchRadius,
        centerX,
        notchRadius,
      )
      ..cubicTo(
        centerX + bottomControlX,
        notchRadius,
        centerX + joinX - arcControlX,
        joinY + arcControlY,
        centerX + joinX,
        joinY,
      )
      ..cubicTo(
        centerX + joinX + transitionControlX,
        joinY - transitionControlY,
        centerX + 40,
        0,
        centerX + shoulderStart,
        0,
      )
      ..lineTo(size.width - cornerRadius, 0)
      ..quadraticBezierTo(size.width, 0, size.width, cornerRadius)
      ..lineTo(size.width, size.height - cornerRadius)
      ..quadraticBezierTo(
        size.width,
        size.height,
        size.width - cornerRadius,
        size.height,
      )
      ..lineTo(cornerRadius, size.height)
      ..quadraticBezierTo(0, size.height, 0, size.height - cornerRadius)
      ..lineTo(0, cornerRadius)
      ..quadraticBezierTo(0, 0, cornerRadius, 0)
      ..close();
  }

  @override
  bool shouldReclip(_NavBarNotchClipper oldClipper) => false;
}

class _AnimatedPillNavItem extends StatelessWidget {
  const _AnimatedPillNavItem({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final _NavItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    if (item.centerAction) {
      return _CenterNavItem(item: item, selected: selected, onTap: onTap);
    }

    final theme = Theme.of(context);
    final color = selected ? _navActiveColor : _navMutedColor;

    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: Tooltip(
        message: item.label,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: SizedBox(
            height: 58,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  selected ? item.selectedIcon : item.icon,
                  size: 19,
                  color: color,
                ),
                const SizedBox(height: 3),
                Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  softWrap: false,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: color,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
                    fontSize: 9.5,
                    height: 1.1,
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

class _CenterNavItem extends StatelessWidget {
  const _CenterNavItem({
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
    final duration = reduceMotion ? Duration.zero : AppMotion.normal;
    final theme = Theme.of(context);

    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      child: Tooltip(
        message: item.label,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          child: SizedBox(
            height: 64,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                Positioned(
                  top: -29,
                  child: AnimatedContainer(
                    duration: duration,
                    curve: Curves.easeInOutCubic,
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [_navCenterStart, _navCenterEnd],
                      ),
                      border: Border.all(
                        color: AppColors.surfaceElevated,
                        width: 3,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.aqua.withValues(alpha: 0.32),
                          blurRadius: selected ? 20 : 15,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Icon(
                      selected ? item.selectedIcon : item.icon,
                      color: AppColors.ink,
                      size: 25,
                    ),
                  ),
                ),
                Positioned(
                  bottom: 16,
                  left: 0,
                  right: 0,
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: selected ? _navActiveColor : _navMutedColor,
                      fontWeight: FontWeight.w800,
                      fontSize: 9.5,
                      height: 1.05,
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
    this.centerAction = false,
  });

  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final bool centerAction;
}
