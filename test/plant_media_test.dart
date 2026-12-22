import 'package:afro_mansin/core/i18n/app_strings.dart';
import 'package:afro_mansin/features/catalogue/domain/catalogue.dart';
import 'package:afro_mansin/features/catalogue/presentation/catalogue_strings.dart';
import 'package:afro_mansin/features/catalogue/presentation/widgets/plant_media.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('optimizedImageUrl', () {
    test('Cloudinary : version 800 px, format et qualité automatiques', () {
      expect(
        optimizedImageUrl(
          'https://res.cloudinary.com/mr72j4bb/image/upload/v17/ama/plantes/sene.jpg',
        ),
        'https://res.cloudinary.com/mr72j4bb/image/upload/w_800,c_limit,q_auto,f_auto/v17/ama/plantes/sene.jpg',
      );
    });

    test('déjà transformée ou autre hébergeur : inchangée', () {
      const transformed =
          'https://res.cloudinary.com/x/image/upload/w_400,c_fill/v1/a.jpg';
      expect(optimizedImageUrl(transformed), transformed);
      const other = 'https://upload.wikimedia.org/a/b/sene.jpg';
      expect(optimizedImageUrl(other), other);
    });
  });

  testWidgets('Le crédit de la photo est affiché sous l’image', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          catalogueStringsProvider.overrideWithValue(
            CatalogueStrings.of(AppLanguage.fr),
          ),
        ],
        child: const MaterialApp(
          home: Scaffold(
            body: PlantGallery(
              photos: [
                PlantPhoto(
                  url: 'https://res.cloudinary.com/x/image/upload/v1/a.jpg',
                  type: 'gros_plan',
                  credit: 'Jean Dupont, CC BY-SA 4.0, Wikimedia Commons',
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(
      find.text('© Jean Dupont, CC BY-SA 4.0, Wikimedia Commons'),
      findsOneWidget,
    );
  });
}
