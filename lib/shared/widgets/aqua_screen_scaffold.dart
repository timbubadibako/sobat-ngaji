import 'package:flutter/material.dart';

import 'neo_glassy_ambient_background.dart';

/// Shared Aqua / Neo-Glassy screen scaffold for top-level learning flow screens.
class AquaScreenScaffold extends StatelessWidget {
  const AquaScreenScaffold({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      body: Stack(
        fit: StackFit.expand,
        children: [
          const NeoGlassyAmbientBackground(),
          SafeArea(child: child),
        ],
      ),
    );
  }
}
