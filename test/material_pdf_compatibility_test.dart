import 'package:campus_app/core/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:printing/printing.dart';

void main() {
  testWidgets(
    'PDF preview uses modern Material and renders private bytes in memory',
    (tester) async {
      const channel = MethodChannel('net.nfet.printing');
      const codec = StandardMethodCodec();
      final messenger = tester.binding.defaultBinaryMessenger;
      final jobs = <int>[];
      final bytes = Uint8List.fromList([
        37,
        80,
        68,
        70,
      ]); // Isolated renderer fixture.
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'printingInfo') return {'canRaster': true};
        if (call.method == 'rasterPdf') {
          jobs.add(call.arguments['job'] as int);
          expect(call.arguments['doc'], bytes);
        }
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.data,
          home: Scaffold(
            body: PdfPreview(
              build: (_) async => bytes,
              allowPrinting: false,
              allowSharing: false,
              canChangePageFormat: false,
              canChangeOrientation: false,
              canDebug: false,
              actions: const [Text('Aksi PDF fixture')],
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();
      await tester.pump();
      expect(jobs, hasLength(1));
      expect(
        find.descendant(
          of: find.byType(PdfPreview),
          matching: find.byType(Material),
        ),
        findsOneWidget,
      );
      expect(
        Theme.of(tester.element(find.text('Aksi PDF fixture'))).primaryColor,
        AppTheme.data.primaryColor,
      );

      Future<void> settleImage() async {
        for (var i = 0; i < 5; i++) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 60)),
          );
          await tester.pump();
        }
      }

      await messenger.handlePlatformMessage(
        channel.name,
        codec.encodeMethodCall(
          MethodCall('onPageRasterized', {
            'job': jobs.single,
            'width': 1,
            'height': 1,
            'image': Uint8List.fromList([255, 0, 0, 255]),
          }),
        ),
        null,
      );
      await settleImage();
      final end = messenger.handlePlatformMessage(
        channel.name,
        codec.encodeMethodCall(
          MethodCall('onPageRasterEnd', {'job': jobs.single, 'error': null}),
        ),
        null,
      );
      await settleImage();
      await end;
      expect(
        find.descendant(
          of: find.byType(PdfPreview),
          matching: find.byType(Image),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      expect(tester.takeException(), isNull);
    },
  );
}
