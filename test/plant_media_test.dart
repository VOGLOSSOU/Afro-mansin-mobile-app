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

    test('plein écran : version plus grande', () {
      expect(
        optimizedImageUrl(
          'https://res.cloudinary.com/x/image/upload/v1/a.jpg',
          width: 1600,
        ),
        'https://res.cloudinary.com/x/image/upload/w_1600,c_limit,q_auto,f_auto/v1/a.jpg',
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

  Widget gallery(List<PlantPhoto> photos) => ProviderScope(
    overrides: [
      catalogueStringsProvider.overrideWithValue(
        CatalogueStrings.of(AppLanguage.fr),
      ),
    ],
    child: MaterialApp(
      home: Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: ListView(children: [PlantGallery(photos: photos)]),
        ),
      ),
    ),
  );

  const aloes = PlantPhoto(
    url: 'https://res.cloudinary.com/x/image/upload/v1/aloes.jpg',
    credit: 'Michael Wolf, CC BY-SA 3.0, Wikimedia Commons',
  );
  const ail = PlantPhoto(
    url: 'https://res.cloudinary.com/x/image/upload/v1/ail.jpg',
    credit: 'Ivar Leidus, CC BY-SA 4.0, Wikimedia Commons',
  );

  testWidgets('La photo occupe toute la largeur, au format 4:3', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(gallery(const [aloes]));
    await tester.pump();
    final size = tester.getSize(find.byType(PageView));
    expect(size.width, 400 - 32); // toute la largeur disponible
    expect(size.height, closeTo((400 - 32) * 3 / 4, 0.1));
  });

  testWidgets('Le bouton agrandir ouvre le plein écran, puis se ferme', (
    tester,
  ) async {
    await tester.pumpWidget(gallery(const [aloes]));
    await tester.pump();
    await tester.tap(find.byTooltip('Agrandir la photo'));
    await tester.pumpAndSettle();
    expect(find.byType(PhotoViewerScreen), findsOneWidget);
    expect(
      find.byType(InteractiveViewer),
      findsOneWidget,
    ); // zoom à deux doigts
    expect(
      find.text('© Michael Wolf, CC BY-SA 3.0, Wikimedia Commons'),
      findsWidgets,
    );
    await tester.tap(find.byTooltip('Fermer'));
    await tester.pumpAndSettle();
    expect(find.byType(PhotoViewerScreen), findsNothing);
  });

  testWidgets('Plusieurs photos : défilement, et le crédit suit la photo', (
    tester,
  ) async {
    await tester.pumpWidget(gallery(const [aloes, ail]));
    await tester.pump();
    Finder position(String label) => find.byWidgetPredicate(
      (w) => w is Semantics && w.properties.label == label,
    );
    expect(position('Photo 1 sur 2'), findsOneWidget);
    expect(find.textContaining('Michael Wolf'), findsOneWidget);
    await tester.fling(find.byType(PageView), const Offset(-400, 0), 1500);
    await tester.pumpAndSettle();
    expect(position('Photo 2 sur 2'), findsOneWidget);
    expect(find.textContaining('Ivar Leidus'), findsOneWidget);
  });
}
