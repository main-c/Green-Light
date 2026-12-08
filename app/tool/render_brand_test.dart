// Renders the app icon and splash images from the real Feu drawing.
//
//   flutter test tool/render_brand_test.dart
//   dart run flutter_launcher_icons
//   dart run flutter_native_splash:create
//
// Outputs go to brand/ (inputs of the two generators, not bundled in the app).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permis_g1/ui/theme.dart';
import 'package:permis_g1/ui/widgets/feu.dart';

const _rim = Color(0xFF6A6C8E);

Future<void> _render(WidgetTester t, String name, double size, Widget child) async {
  final key = GlobalKey();
  t.view.physicalSize = Size(size, size);
  t.view.devicePixelRatio = 1;
  await t.pumpWidget(Directionality(
    textDirection: TextDirection.ltr,
    child: Center(
      child: RepaintBoundary(
        key: key,
        child: SizedBox.square(dimension: size, child: child),
      ),
    ),
  ));
  await t.pump();
  await t.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage();
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('brand/$name');
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes!.buffer.asUint8List());
  });
  addTearDown(t.view.reset);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('app icon (full, opaque)', (t) async {
    await _render(
      t,
      'icon_1024.png',
      1024,
      const ColoredBox(
        color: AppColors.yellow,
        child: Center(
          child: Feu(mood: FeuMood.idle, height: 860, animate: false),
        ),
      ),
    );
  });

  testWidgets('android adaptive icon foreground', (t) async {
    await _render(
      t,
      'icon_foreground.png',
      1024,
      // As big as Android's safe circle (diameter 676 px of 1024) allows;
      // nudged up because the pole makes the drawing bottom-heavy.
      Center(
        child: Transform.translate(
          offset: const Offset(0, -30),
          child: const Feu(mood: FeuMood.idle, height: 820, animate: false),
        ),
      ),
    );
  });

  testWidgets('splash logo (lamps off)', (t) async {
    await _render(
      t,
      'splash_logo.png',
      768,
      const Center(
        child: Feu(
            mood: FeuMood.idle,
            height: 700,
            face: false,
            lamps: [0, 0, 0],
            outline: _rim,
            animate: false),
      ),
    );
  });

  testWidgets('android 12 splash logo (fits the circle mask)', (t) async {
    await _render(
      t,
      'splash_android12.png',
      1152,
      const Center(
        child: Feu(
            mood: FeuMood.idle,
            height: 640,
            face: false,
            lamps: [0, 0, 0],
            outline: _rim,
            animate: false),
      ),
    );
  });
}
