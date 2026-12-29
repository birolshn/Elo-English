import 'package:elo/providers/auth_provider.dart';
import 'package:elo/screens/privacy_policy_screen.dart';
import 'package:elo/widgets/ai_consent_dialog.dart';
import 'package:elo/widgets/delete_account_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_helpers.dart';

/// Firebase'e gitmeden hesap silme sonucunu taklit eder
class FakeAuthProvider extends ChangeNotifier implements AuthProvider {
  FakeAuthProvider({this.needsPasswordToDelete = true});

  @override
  final bool needsPasswordToDelete;
  @override
  String? errorMessage;
  bool cancelled = false;
  final List<String?> passwords = [];

  @override
  Future<bool> deleteAccount({String? password}) async {
    passwords.add(password);
    if (cancelled) {
      errorMessage = null;
      return false;
    }
    if (needsPasswordToDelete && password != 'right') {
      errorMessage = 'Incorrect password. Please try again.';
      return false;
    }
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('AI consent', () {
    late List<bool> results;

    Future<void> open(WidgetTester tester) async {
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => results.add(await ensureAiConsent(context)),
            child: const Text('start'),
          ),
        ),
      ));
      await tester.tap(find.text('start'));
      await tester.pumpAndSettle();
    }

    setUp(() => results = []);

    testWidgets('names Google Gemini and asks only until agreed', (tester) async {
      await open(tester);
      expect(find.textContaining('Google Gemini'), findsOneWidget);
      await tester.tap(find.text('Agree & continue'));
      await tester.pumpAndSettle();
      expect(results, [true]);

      await tester.tap(find.text('start'));
      await tester.pumpAndSettle();
      expect(find.byType(AiConsentDialog), findsNothing);
      expect(results, [true, true]);
    });

    testWidgets('declining blocks and asks again next time', (tester) async {
      await open(tester);
      await tester.tap(find.text('Not now'));
      await tester.pumpAndSettle();
      expect(results, [false]);

      await tester.tap(find.text('start'));
      await tester.pumpAndSettle();
      expect(find.byType(AiConsentDialog), findsOneWidget);
    });

    testWidgets('privacy policy opens and returns to the question', (tester) async {
      await open(tester);
      await tester.ensureVisible(find.text('Read the Privacy Policy'));
      await tester.tap(find.text('Read the Privacy Policy'));
      await tester.pumpAndSettle();
      expect(find.byType(PrivacyPolicyScreen), findsOneWidget);
      expect(find.text('3. AI Features'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back_ios));
      await tester.pumpAndSettle();
      expect(find.byType(AiConsentDialog), findsOneWidget);
      expect(results, isEmpty);
    });

    for (final width in phoneWidths) {
      testWidgets('fits a $width pt phone', (tester) async {
        await setScreen(tester, width, height: 600);
        await open(tester);
        expect(tester.takeException(), isNull);
        expect(find.text('Agree & continue').hitTestable(), findsOneWidget);
      });
    }
  });

  group('Delete account', () {
    Future<void> open(WidgetTester tester, FakeAuthProvider auth) async {
      await tester.pumpWidget(ChangeNotifierProvider<AuthProvider>.value(
        value: auth,
        child: MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => showDialog(
                context: context,
                builder: (_) => const DeleteAccountDialog(),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    Future<void> confirm(WidgetTester tester) async {
      await tester.tap(find.text('Yes, Delete'));
      await tester.pumpAndSettle();
    }

    testWidgets('email account needs the right password', (tester) async {
      SharedPreferences.setMockInitialValues({'ai_data_consent_v1': true});
      final auth = FakeAuthProvider();
      await open(tester, auth);

      await confirm(tester);
      expect(auth.passwords, isEmpty);
      expect(find.text('Enter your password to continue.'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'wrong');
      await confirm(tester);
      expect(find.text('Incorrect password. Please try again.'), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('ai_data_consent_v1'), isTrue);

      await tester.enterText(find.byType(TextField), 'right');
      await confirm(tester);
      expect(find.byType(DeleteAccountDialog), findsNothing);
      expect(prefs.getBool('ai_data_consent_v1'), isNull);
    });

    testWidgets('Apple account has no password; cancelling shows no error', (tester) async {
      final auth = FakeAuthProvider(needsPasswordToDelete: false)..cancelled = true;
      await open(tester, auth);
      expect(find.byType(TextField), findsNothing);
      await confirm(tester);
      expect(auth.passwords, [null]);
      expect(find.byType(DeleteAccountDialog), findsOneWidget);

      auth.cancelled = false;
      await confirm(tester);
      expect(find.byType(DeleteAccountDialog), findsNothing);
    });
  });
}
