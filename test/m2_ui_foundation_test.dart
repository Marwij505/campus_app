import 'dart:io';
import 'dart:ui' as ui;

import 'package:campus_app/core/app_theme.dart';
import 'package:campus_app/features/academic/academic_page.dart';
import 'package:campus_app/shared/pixel_widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'm2_academic_test.dart' show FixtureAcademicRepository;

void main() {
  setUpAll(() async {
    for (final family in ['SpaceMono', 'PressStart2P']) {
      await (FontLoader(
        family,
      )..addFont(rootBundle.load('assets/fonts/$family-Regular.ttf'))).load();
    }
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  for (final config in [(320.0, 1.0), (390.0, 2.0), (1100.0, 1.0)]) {
    testWidgets(
      'Academic feature navigation and layout ${config.$1} scale ${config.$2}',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(config.$1, 1000);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final repo = FixtureAcademicRepository();
        final boundary = GlobalKey();
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.data,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(config.$2)),
              child: child!,
            ),
            home: RepaintBoundary(
              key: boundary,
              child: AcademicPage(repository: repo),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final content = find.descendant(
          of: find.byType(AcademicPage),
          matching: find.byType(ListView),
        );
        final pageScrollable = find.descendant(
          of: content,
          matching: find.byType(Scrollable),
        ).first;
        for (final destination in academicDestinations) {
          // Navigation shares the lazy list with the feature content. After
          // visiting KRS it can be unmounted, so ensureVisible alone cannot find
          // it. Scroll back normally, then reveal navigation from the top.
          final scrollState = tester.state<ScrollableState>(pageScrollable);
          for (var attempt = 0;
              attempt < 40 &&
                  scrollState.position.pixels >
                      scrollState.position.minScrollExtent + 1;
              attempt++) {
            await tester.drag(pageScrollable, const Offset(0, 400));
            await tester.pumpAndSettle();
          }
          expect(
            scrollState.position.pixels,
            closeTo(scrollState.position.minScrollExtent, 1),
            reason: 'Return to navigation before $destination',
          );
          await tester.scrollUntilVisible(
            find.byType(CampusSectionNavigation),
            250,
            scrollable: pageScrollable,
          );
          await tester.pumpAndSettle();
          expect(find.byType(CampusSectionNavigation), findsOneWidget);
          final label = destination == 'Notifikasi'
              ? 'Notifikasi (0)'
              : destination;
          if (config.$1 < 700 || config.$2 > 1.3) {
            expect(find.text('Menu layanan'), findsOneWidget);
            await tester.ensureVisible(find.text('Menu layanan'));
            await tester.tap(find.text('Menu layanan'));
            await tester.pumpAndSettle();
            final item = find.widgetWithText(ListTile, label);
            expect(find.byType(BottomSheet), findsOneWidget);
            await tester.scrollUntilVisible(
              item,
              180,
              scrollable: find.descendant(
                of: find.byType(BottomSheet),
                matching: find.byType(Scrollable),
              ).first,
            );
            expect(item, findsOneWidget);
            await tester.tap(item);
          } else {
            final item = find.widgetWithText(ChoiceChip, label);
            await tester.ensureVisible(item);
            await tester.tap(item);
          }
          await tester.pumpAndSettle();
          expect(
            find.descendant(
              of: find.byType(AppBar),
              matching: find.text(academicTitle(destination)),
            ),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull, reason: destination);
          if (destination == 'KRS') {
            // On narrow/large-text layouts the summary fills the viewport.
            // Exercise real scrolling so the lazily built course card exists.
            await tester.scrollUntilVisible(
              find.byType(CheckboxListTile),
              250,
              scrollable: pageScrollable,
            );
            await tester.pumpAndSettle();
            expect(
              tester.takeException(),
              isNull,
              reason: 'KRS scrolled layout',
            );
            expect(find.byType(CheckboxListTile), findsOneWidget);
            expect(
              tester
                  .widget<CheckboxListTile>(find.byType(CheckboxListTile))
                  .onChanged,
              isNull,
            );
            await tester.runAsync(() async {
              final picture =
                  await (boundary.currentContext!.findRenderObject()
                          as RenderRepaintBoundary)
                      .toImage();
              final bytes = await picture.toByteData(
                format: ui.ImageByteFormat.png,
              );
              final file = File(
                'build/m2-ui-foundation/academic-${config.$1.toInt()}.png',
              );
              await file.parent.create(recursive: true);
              await file.writeAsBytes(bytes!.buffer.asUint8List());
              picture.dispose();
            });
          }
        }
        expect(repo.actions, isEmpty);
        expect(
          repo.reads,
          1,
        ); // Section navigation must reuse the loaded state.
        await tester.pumpWidget(const SizedBox());
      },
    );
  }
}
