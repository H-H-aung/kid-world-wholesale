import 'package:kids_wholesale/widgets/brand_logo.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:kids_wholesale/data/app_store.dart';
import 'package:kids_wholesale/main.dart';
import 'package:kids_wholesale/screens/auth_screen.dart';
import 'package:kids_wholesale/screens/main_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Startup requires authentication and reacts to session changes', (
    tester,
  ) async {
    final store = AppStore();
    await tester.pumpWidget(KidsMartApp(store: store));
    expect(find.byType(BrandLogo), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pumpAndSettle();
    expect(find.byType(AuthScreen), findsOneWidget);
    expect(find.byType(MainShell), findsNothing);
    expect(find.byTooltip('Back'), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(AuthScreen), findsOneWidget);

    await store.saveSession(
      name: 'Test User',
      email: 'test@example.com',
      accessToken: 'test-token',
    );
    await tester.pumpAndSettle();
    expect(find.byType(MainShell), findsOneWidget);
    expect(find.byType(AuthScreen), findsNothing);

    await store.signOut();
    await tester.pumpAndSettle();
    expect(find.byType(AuthScreen), findsOneWidget);
    expect(find.byType(MainShell), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Saved session opens the shop after splash', (tester) async {
    SharedPreferences.setMockInitialValues({
      AppStore.storageKey:
          '{"name":"Test User","email":"test@example.com","accessToken":"test-token"}',
    });
    final store = AppStore(preferences: await SharedPreferences.getInstance());
    await tester.pumpWidget(KidsMartApp(store: store));
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pumpAndSettle();
    expect(find.byType(MainShell), findsOneWidget);
    expect(find.byType(AuthScreen), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
