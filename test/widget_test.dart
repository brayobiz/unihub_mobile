import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unihub_mobile/main.dart';
import 'package:unihub_mobile/features/auth/shared/providers.dart';

void main() {
  testWidgets('App load smoke test', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final pref = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(pref),
        ],
        child: const UlifyApp(),
      ),
    );

    expect(find.byType(UlifyApp), findsOneWidget);
  });
}
