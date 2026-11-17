import 'package:flutter/material.dart';

/// Standard responsive breakpoints based on Material 3 Window Size Classes.
class Breakpoints {
  const Breakpoints._();

  static const double compactMax = 599.0;
  static const double mediumMin = 600.0;
  static const double mediumMax = 839.0;
  static const double expandedMin = 840.0;

  static const double maxPillWidth = 520.0;
  static const double maxContentWidth = 1120.0;
}

/// Declarative responsive wrapper widget for phone vs tablet layouts.
class ResponsiveLayout extends StatelessWidget {
  const ResponsiveLayout({
    required this.compact,
    this.medium,
    this.expanded,
    super.key,
  });

  /// Handphone portrait (< 600 dp).
  final Widget compact;

  /// Foldables, mini tablets, and phone landscape (600 - 839 dp).
  final Widget? medium;

  /// Standard tablets and iPads (>= 840 dp).
  final Widget? expanded;

  /// Returns true if viewport width is less than 600 dp.
  static bool isCompact(BuildContext context) =>
      MediaQuery.sizeOf(context).width < Breakpoints.mediumMin;

  /// Returns true if viewport width is between 600 dp and 839 dp.
  static bool isMedium(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return width >= Breakpoints.mediumMin && width < Breakpoints.expandedMin;
  }

  /// Returns true if viewport width is 840 dp or greater.
  static bool isExpanded(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= Breakpoints.expandedMin;

  /// Returns true if device is in tablet or wide landscape mode (width >= 600 dp).
  static bool isTablet(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= Breakpoints.mediumMin;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width >= Breakpoints.expandedMin && expanded != null) {
      return expanded!;
    }
    if (width >= Breakpoints.mediumMin && medium != null) {
      return medium!;
    }
    return compact;
  }
}
