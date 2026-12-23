import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:library_app/l10n/app_localizations.dart';

void main() {
  group('AppLocalizations', () {
    test('supports Arabic and English', () {
      expect(AppLocalizations.supportedLocales.map((locale) => locale.languageCode).toSet(), {
        'ar',
        'en',
      });
    });

    test('returns distinct strings for each language and falls back to the key', () {
      final arabic = AppLocalizations(const Locale('ar'));
      final english = AppLocalizations(const Locale('en'));

      expect(arabic.t('login'), isNotEmpty);
      expect(english.t('login'), isNotEmpty);
      expect(arabic.t('login'), isNot(english.t('login')));
      expect(arabic.t('thisKeyDoesNotExist'), 'thisKeyDoesNotExist');
    });

    test('interpolates placeholders', () {
      final english = AppLocalizations(const Locale('en'));
      expect(english.t('orderNumber', {'id': '42'}), contains('42'));
    });

    testWidgets('exposes the delegate', (tester) async {
      late AppLocalizations localizations;

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: Builder(
            builder: (context) {
              localizations = AppLocalizations.of(context);
              return Text(localizations.t('login'));
            },
          ),
        ),
      );

      expect(find.text(localizations.t('login')), findsOneWidget);
    });
  });
}
