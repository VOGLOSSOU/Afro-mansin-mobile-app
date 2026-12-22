import 'package:afro_mansin/core/i18n/app_strings.dart';
import 'package:afro_mansin/features/catalogue/presentation/catalogue_strings.dart';
import 'package:afro_mansin/features/catalogue/presentation/widgets/catalogue_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'Chargement long : explique que le serveur démarre, sinon simple indicateur',
    (tester) async {
      final strings = CatalogueStrings.of(AppLanguage.fr);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [catalogueStringsProvider.overrideWithValue(strings)],
          child: const MaterialApp(home: Scaffold(body: CatalogueLoading())),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text(strings.slowLoading), findsNothing);

      await tester.pump(
        CatalogueLoading.slowAfter + const Duration(seconds: 1),
      );
      expect(find.text(strings.slowLoading), findsOneWidget);
    },
  );
}
