import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Live App Feature Flags from Supabase PostgreSQL (`public.app_flags`)
final appFlagsProvider = AsyncNotifierProvider<AppFlagsNotifier, Map<String, dynamic>>(
  AppFlagsNotifier.new,
);

class AppFlagsNotifier extends AsyncNotifier<Map<String, dynamic>> {
  @override
  Future<Map<String, dynamic>> build() async {
    try {
      final rows = await Supabase.instance.client
          .from('app_flags')
          .select('key, value');

      final flags = <String, dynamic>{};
      for (final r in rows as List<dynamic>) {
        if (r is Map<String, dynamic>) {
          flags[r['key'] as String] = r['value'];
        }
      }
      return flags;
    } catch (_) {
      // Safe offline defaults
      return const {
        'splash_bypass': false,
        'auth_bypass': false,
        'maintenance_mode': false,
      };
    }
  }

  bool isEnabled(String key, {bool defaultValue = false}) {
    final val = state.value?[key];
    if (val is bool) return val;
    return defaultValue;
  }
}
