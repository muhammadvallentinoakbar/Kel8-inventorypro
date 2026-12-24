import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

import 'package:inventory_pro/widgets/luxury_toast.dart';

void main() {
  setUp(() {
    Get.reset();
    Get.testMode = true;
    LuxuryToast.dismissAll();
  });

  tearDown(() {
    LuxuryToast.dismissAll();
    Get.reset();
  });

  testWidgets(
    'LuxuryToast renders all 4 notification types with close button',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: const [
                LuxuryToastCard(
                  type: LuxuryToastType.success,
                  title: 'Berhasil!',
                  message: 'Barang berhasil ditambahkan ke inventaris.',
                  progress: 0.75,
                ),
                SizedBox(height: 12),
                LuxuryToastCard(
                  type: LuxuryToastType.error,
                  title: 'Terjadi Kesalahan',
                  message: 'Data barang gagal disimpan. Silakan coba kembali.',
                  progress: 0.5,
                ),
                SizedBox(height: 12),
                LuxuryToastCard(
                  type: LuxuryToastType.warning,
                  title: 'Stok Menipis',
                  message: 'Stok barang sudah berada di bawah batas minimum.',
                  progress: 0.35,
                ),
                SizedBox(height: 12),
                LuxuryToastCard(
                  type: LuxuryToastType.info,
                  title: 'Informasi',
                  message: 'Data sedang diproses, silakan tunggu.',
                  progress: 0.9,
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Berhasil!'), findsOneWidget);
      expect(find.text('Terjadi Kesalahan'), findsOneWidget);
      expect(find.text('Stok Menipis'), findsOneWidget);
      expect(find.text('Informasi'), findsOneWidget);
      expect(find.byIcon(Icons.check_circle_outline_rounded), findsOneWidget);
      expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
      expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
      expect(find.byIcon(Icons.info_outline_rounded), findsOneWidget);
      expect(find.byIcon(Icons.close_rounded), findsNWidgets(4));
    },
  );

  testWidgets(
    'LuxuryToast queues multiple notifications sequentially on desktop and mobile',
    (WidgetTester tester) async {
      Get.testMode = false;
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const GetMaterialApp(
          home: Scaffold(body: Center(child: Text('Home'))),
        ),
      );
      await tester.pumpAndSettle();

      LuxuryToast.show(
        title: 'Notifikasi Pertama',
        message: 'Data pertama berhasil disimpan.',
        type: LuxuryToastType.success,
        duration: const Duration(seconds: 3),
      );
      LuxuryToast.show(
        title: 'Notifikasi Kedua',
        message: 'Periksa kembali jumlah stok barang.',
        type: LuxuryToastType.warning,
        duration: const Duration(seconds: 3),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 280));

      // Hanya notifikasi pertama yang tampil; kedua menunggu dalam antrean.
      expect(find.text('Notifikasi Pertama'), findsOneWidget);
      expect(find.text('Notifikasi Kedua'), findsNothing);

      // Verifikasi posisi pojok kanan bawah di desktop.
      final overlaySize = tester.getSize(find.byType(Overlay));
      final mqSize = MediaQuery.sizeOf(
        tester.element(find.byType(LuxuryToastCard)),
      );
      final cardRect = tester.getRect(find.byType(LuxuryToastCard));
      expect(
        cardRect.right,
        closeTo(overlaySize.width - 24, 1.0),
        reason: 'overlay=$overlaySize mq=$mqSize card=$cardRect',
      );

      // Tutup manual lewat tombol X -> notifikasi kedua muncul.
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Notifikasi Pertama'), findsNothing);
      expect(find.text('Notifikasi Kedua'), findsOneWidget);

      // Bersihkan timer agar test teardown bersih.
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
    },
  );
}
