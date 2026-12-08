import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../auth/shared/providers.dart';

final mainNavigationIndexProvider = StateProvider<int>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  // Persist index so it survives process death/restarts
  final rawIndex = prefs.getInt('main_nav_index') ?? 0;
  // Valid indices are 0 (Home), 1 (Market), 2 (Housing), 3 (Chat)
  final savedIndex = (rawIndex >= 4 || rawIndex < 0) ? 0 : rawIndex;
  
  // Clear index on logout or change
  ref.listenSelf((previous, next) {
    if (previous != next) {
      final safeNext = (next >= 4 || next < 0) ? 0 : next;
      prefs.setInt('main_nav_index', safeNext);
    }
  });

  return savedIndex;
});
