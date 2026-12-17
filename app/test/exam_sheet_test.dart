import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:permis_g1/data/question.dart';
import 'package:permis_g1/logic/app_state.dart';
import 'package:permis_g1/ui/widgets/exam_date.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('first-launch sheet: "pick my date" opens the date picker', (
    t,
  ) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 2.625;
    addTearDown(t.view.reset);
    final bank = parseQuestionBank(
      File('assets/data/questions.json').readAsStringSync(),
    );
    await t.pumpWidget(
      AppScope(
        state: AppState(bank: bank),
        child: MaterialApp(
          locale: const Locale('fr'),
          supportedLocales: const [Locale('fr'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Builder(
            builder: (c) => TextButton(
              onPressed: () => askExamDate(c),
              child: const Text('go'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('go'));
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 100)); // sheet slides in
    }
    await t.tap(find.text('Choisir ma date'));
    for (var i = 0; i < 10; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(DatePickerDialog), findsOneWidget);
  });
}
