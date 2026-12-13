import 'package:flutter_test/flutter_test.dart';
import 'package:studio_self_photo/main.dart';

void main() {
  testWidgets(
    'Beranda Publik Studio Self-Photo tampil',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const StudioSelfPhotoApp(),
      );

      expect(
        find.text('Studio Self-Photo'),
        findsOneWidget,
      );

      expect(
        find.text('Booking Sekarang'),
        findsOneWidget,
      );
    },
  );
}