import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kyuuyu_cho/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

FuelRecord _record({
  required int amountYen,
  required ExpenseCategory category,
  int businessUsePercent = 0,
  DateTime? date,
  String carName = '仕事用',
}) {
  return FuelRecord(
    carId: 'car_work',
    carName: carName,
    date: date ?? DateTime(2026, 12, 2),
    odometerKm: 1000,
    liters: 10,
    amountYen: amountYen,
    isFullTank: true,
    expenseCategory: category,
    businessUsePercent: businessUsePercent,
  );
}

void main() {
  test('missing and unknown categories stay personal', () {
    final missing = FuelRecord.fromJson({
      'carName': '仕事用',
      'date': '2026-05-01T00:00:00.000',
      'amountYen': 1200,
    });
    final unknown = FuelRecord.fromJson({
      'carName': '仕事用',
      'date': '2026-05-01T00:00:00.000',
      'amountYen': 800,
      'expenseCategory': 'parking',
    });

    expect(missing.expenseCategory, ExpenseCategory.personal);
    expect(missing.businessUsePercent, 0);
    expect(missing.deductibleAmountYen, 0);
    expect(unknown.expenseCategory, ExpenseCategory.personal);
  });

  test('category gross amounts add up to the period total', () {
    final now = DateTime(2026, 12, 3);
    final records = [
      _record(
        amountYen: 10000,
        category: ExpenseCategory.business,
        businessUsePercent: 100,
      ),
      _record(
        amountYen: 8000,
        category: ExpenseCategory.split,
        businessUsePercent: 40,
        date: DateTime(2026, 11, 21),
      ),
      _record(
        amountYen: 6000,
        category: ExpenseCategory.personal,
        date: DateTime(2026, 10, 24),
      ),
      _record(
        amountYen: 4500,
        category: ExpenseCategory.personal,
        date: DateTime(2026, 12, 1),
        carName: '私用',
      ),
      _record(
        amountYen: 7000,
        category: ExpenseCategory.business,
        businessUsePercent: 100,
        date: DateTime(2026, 11, 27),
        carName: '私用',
      ),
      _record(
        amountYen: 900,
        category: ExpenseCategory.personal,
        date: DateTime(2025, 12, 1),
      ),
    ];

    final yearRecords = records
        .where((record) => recordInSpendPeriod(record, SpendPeriod.year, now))
        .toList();
    final spends = categorySpendOf(yearRecords);
    final gross = spends.fold<int>(0, (sum, spend) => sum + spend.grossYen);
    final yearTotal = yearRecords.fold<int>(
      0,
      (sum, record) => sum + record.amountYen,
    );

    expect(spends.map((spend) => spend.category), ExpenseCategory.values);
    expect(gross, yearTotal);
    expect(gross, 35500);
    expect(spends[0].grossYen, 10500);
    expect(spends[1].grossYen, 17000);
    expect(spends[1].deductibleYen, 17000);
    expect(spends[2].grossYen, 8000);
    expect(spends[2].deductibleYen, 3200);

    final monthRecords = records
        .where((record) => recordInSpendPeriod(record, SpendPeriod.month, now))
        .toList();
    final monthSpends = categorySpendOf(monthRecords);
    expect(
      monthSpends.fold<int>(0, (sum, spend) => sum + spend.grossYen),
      monthRecords.fold<int>(0, (sum, record) => sum + record.amountYen),
    );
    expect(monthSpends[1].grossYen, 10000);
    expect(monthSpends[0].grossYen, 4500);
    expect(monthSpends[2].grossYen, 0);
  });

  test('each month split adds up to that month and the period', () {
    final now = DateTime(2026, 12, 3);
    final records = [
      _record(
        amountYen: 10000,
        category: ExpenseCategory.business,
        businessUsePercent: 100,
      ),
      _record(
        amountYen: 8000,
        category: ExpenseCategory.split,
        businessUsePercent: 40,
        date: DateTime(2026, 11, 21),
      ),
      _record(
        amountYen: 6000,
        category: ExpenseCategory.personal,
        date: DateTime(2026, 10, 24),
      ),
      _record(
        amountYen: 4500,
        category: ExpenseCategory.personal,
        date: DateTime(2026, 12, 1),
        carName: '私用',
      ),
      _record(
        amountYen: 7000,
        category: ExpenseCategory.business,
        businessUsePercent: 100,
        date: DateTime(2026, 11, 27),
        carName: '私用',
      ),
      _record(
        amountYen: 900,
        category: ExpenseCategory.personal,
        date: DateTime(2025, 12, 1),
      ),
    ];

    final year = monthCategoryTotalsOf(records, SpendPeriod.year, now);
    expect(year, hasLength(12));
    expect(year.fold<int>(0, (sum, month) => sum + month.totalYen), 35500);
    expect(year[9].personalYen, 6000);
    expect(year[9].totalYen, 6000);
    expect(year[10].businessYen, 7000);
    expect(year[10].splitYen, 8000);
    expect(year[10].totalYen, 15000);
    expect(year[11].personalYen, 4500);
    expect(year[11].businessYen, 10000);
    expect(year[11].splitYen, 0);
    expect(year[11].totalYen, 14500);

    final all = monthCategoryTotalsOf(records, SpendPeriod.all, now);
    expect(all.first.year, 2025);
    expect(all.first.personalYen, 900);
    expect(all.fold<int>(0, (sum, month) => sum + month.totalYen), 36400);
  });

  testWidgets('stats shows category totals that open the fills', (
    tester,
  ) async {
    TestWidgetsFlutterBinding.ensureInitialized();
    const channel = MethodChannel('jp.ayato.kyuuyuCho/pdf_report');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'documentsDirectoryPath') {
            return '/tmp';
          }
          return null;
        });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    final now = DateTime.now();
    String iso(DateTime date) =>
        DateTime(date.year, date.month, date.day).toIso8601String();
    Map<String, Object?> record({
      required String carId,
      required String carName,
      required int amountYen,
      required String category,
      required int percent,
    }) {
      return {
        'carId': carId,
        'carName': carName,
        'date': iso(now),
        'odometerKm': 1000,
        'liters': 10,
        'amountYen': amountYen,
        'isFullTank': true,
        'hasReceipt': false,
        'memo': '',
        'expenseCategory': category,
        'businessUsePercent': percent,
      };
    }

    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({
      'setup_complete': true,
      'selected_car': 'car_work',
      'pro_unlocked': true,
      'language_preference': 'japanese',
      'theme_preference': 'dark',
      'unit_preference': 'metric',
      'cars': jsonEncode([
        {'id': 'car_work', 'name': '仕事用', 'model': 'Prius'},
        {'id': 'car_private', 'name': '私用', 'model': 'N-Box'},
      ]),
      'fuel_records': jsonEncode([
        record(
          carId: 'car_work',
          carName: '仕事用 / Prius',
          amountYen: 2000,
          category: 'business',
          percent: 100,
        ),
        record(
          carId: 'car_work',
          carName: '仕事用 / Prius',
          amountYen: 4000,
          category: 'split',
          percent: 50,
        ),
        record(
          carId: 'car_work',
          carName: '仕事用 / Prius',
          amountYen: 1000,
          category: 'personal',
          percent: 0,
        ),
        record(
          carId: 'car_private',
          carName: '私用 / N-Box',
          amountYen: 500,
          category: 'personal',
          percent: 0,
        ),
      ]),
    });

    await tester.pumpWidget(const KyuuyuChoApp());
    await tester.pumpAndSettle();

    expect(find.text('今年の区分'), findsOneWidget);
    expect(find.text('¥7,000'), findsWidgets);
    expect(find.text('¥1,000'), findsWidgets);
    expect(find.text('¥2,000'), findsWidgets);
    expect(find.text('¥4,000'), findsWidgets);
    expect(find.text('個人'), findsWidgets);

    await tester.tap(find.byIcon(Icons.insert_chart_outlined));
    await tester.pumpAndSettle();

    final stats = find.byType(SummaryPage);
    expect(
      find.descendant(of: stats, matching: find.text('区分別')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: stats, matching: find.text('¥7,500')),
      findsWidgets,
    );
    expect(
      find.descendant(of: stats, matching: find.text('¥1,500')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: stats, matching: find.text('¥2,000')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: stats, matching: find.text('¥4,000')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: stats, matching: find.textContaining('個人 ¥1,500')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: stats, matching: find.textContaining('経費 ¥2,000')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: stats, matching: find.textContaining('按分 ¥4,000')),
      findsOneWidget,
    );

    await tester.tap(
      find.descendant(of: stats, matching: find.text('按分')).first,
    );
    await tester.pumpAndSettle();

    expect(find.text('この区分の記録はありません'), findsNothing);
    expect(find.text('¥4,000'), findsWidgets);
    expect(find.text('¥2,000'), findsWidgets);
    expect(find.textContaining('仕事用 / Prius'), findsWidgets);
  });

  testWidgets('free edit keeps the stored category', (tester) async {
    await _bootCategoryApp(
      tester,
      proUnlocked: false,
      records: [
        _storedRecord(
          carId: 'car_work',
          carName: '仕事用 / Prius',
          amountYen: 3000,
          category: 'business',
          percent: 100,
        ),
      ],
    );

    expect(find.textContaining('経費 100%'), findsOneWidget);
    await tester.tap(find.textContaining('経費 100%'));
    await tester.pumpAndSettle();
    expect(find.text('経費区分'), findsNothing);
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(find.textContaining('経費 100%'), findsOneWidget);
    expect(find.text('¥3,000'), findsWidgets);
  });

  testWidgets('editing a fill from the detail updates the totals', (
    tester,
  ) async {
    await _bootCategoryApp(
      tester,
      proUnlocked: true,
      records: [
        _storedRecord(
          carId: 'car_work',
          carName: '仕事用 / Prius',
          amountYen: 4000,
          category: 'split',
          percent: 50,
        ),
        _storedRecord(
          carId: 'car_work',
          carName: '仕事用 / Prius',
          amountYen: 1000,
          category: 'personal',
          percent: 0,
        ),
      ],
    );

    await tester.tap(find.byIcon(Icons.insert_chart_outlined));
    await tester.pumpAndSettle();
    final stats = find.byType(SummaryPage);
    await tester.tap(
      find.descendant(of: stats, matching: find.text('按分')).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('仕事用 / Prius'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('経費'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    expect(find.text('この区分の記録はありません'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    final updated = find.byType(SummaryPage);
    expect(
      find.descendant(of: updated, matching: find.text('¥4,000')),
      findsWidgets,
    );
    expect(
      find.descendant(of: updated, matching: find.text('¥0')),
      findsWidgets,
    );
    expect(
      find.descendant(of: updated, matching: find.textContaining('経費 ¥4,000')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: updated, matching: find.textContaining('按分 ¥')),
      findsNothing,
    );
  });

  testWidgets('home history lists only the selected period', (tester) async {
    final now = DateTime.now();
    await _bootCategoryApp(
      tester,
      proUnlocked: true,
      records: [
        _storedRecord(
          carId: 'car_work',
          carName: '仕事用 / Prius',
          amountYen: 10000,
          category: 'business',
          percent: 100,
        ),
        _storedRecord(
          carId: 'car_work',
          carName: '仕事用 / Prius',
          amountYen: 6000,
          category: 'personal',
          percent: 0,
          date: DateTime(now.year - 1, 6, 15),
        ),
      ],
    );

    expect(find.text('今年の給油履歴'), findsOneWidget);
    expect(find.textContaining('¥10,000'), findsWidgets);
    expect(find.textContaining('¥6,000'), findsNothing);

    await tester.tap(find.text('今月').last);
    await tester.pumpAndSettle();
    expect(find.text('今月の給油履歴'), findsOneWidget);
    expect(find.textContaining('¥10,000'), findsWidgets);
    expect(find.textContaining('¥6,000'), findsNothing);
  });

  testWidgets('empty period does not list fills from another year', (
    tester,
  ) async {
    final now = DateTime.now();
    await _bootCategoryApp(
      tester,
      proUnlocked: false,
      records: [
        _storedRecord(
          carId: 'car_work',
          carName: '仕事用 / Prius',
          amountYen: 6000,
          category: 'personal',
          percent: 0,
          date: DateTime(now.year - 1, 6, 15),
        ),
      ],
    );
    expect(find.text('今年の給油履歴'), findsOneWidget);
    expect(find.textContaining('の給油記録はありません'), findsOneWidget);
    expect(find.textContaining('¥6,000'), findsNothing);
    expect(find.text('¥0'), findsWidgets);
  });

  testWidgets('new-record hint does not cover a history row', (tester) async {
    await _bootCategoryApp(
      tester,
      proUnlocked: true,
      surface: const Size(400, 640),
      records: [
        _storedRecord(
          carId: 'car_work',
          carName: '仕事用 / Prius',
          amountYen: 10000,
          category: 'business',
          percent: 100,
        ),
        _storedRecord(
          carId: 'car_work',
          carName: '仕事用 / Prius',
          amountYen: 8000,
          category: 'split',
          percent: 40,
        ),
        _storedRecord(
          carId: 'car_work',
          carName: '仕事用 / Prius',
          amountYen: 6000,
          category: 'personal',
          percent: 0,
        ),
      ],
      settle: false,
    );
    await tester.pump(const Duration(milliseconds: 800));
    expect(find.text('新規記録はこちら'), findsOneWidget);
    await tester.drag(find.text('今年').first, const Offset(0, -420));
    await tester.pump();

    final hint = tester.getRect(find.text('新規記録はこちら'));
    final rows = find.textContaining('レシートなし');
    expect(rows, findsWidgets);
    for (var index = 0; index < rows.evaluate().length; index += 1) {
      expect(hint.overlaps(tester.getRect(rows.at(index))), isFalse);
    }
  });
}

Map<String, Object?> _storedRecord({
  required String carId,
  required String carName,
  required int amountYen,
  required String category,
  required int percent,
  DateTime? date,
}) {
  final now = date ?? DateTime.now();
  return {
    'carId': carId,
    'carName': carName,
    'date': DateTime(now.year, now.month, now.day).toIso8601String(),
    'odometerKm': 12000,
    'liters': 20,
    'amountYen': amountYen,
    'isFullTank': true,
    'hasReceipt': false,
    'memo': '',
    'expenseCategory': category,
    'businessUsePercent': percent,
  };
}

Future<void> _bootCategoryApp(
  WidgetTester tester, {
  required bool proUnlocked,
  required List<Map<String, Object?>> records,
  bool settle = true,
  Size surface = const Size(900, 1600),
}) async {
  const channel = MethodChannel('jp.ayato.kyuuyuCho/pdf_report');
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'documentsDirectoryPath') {
          return '/tmp';
        }
        return null;
      });
  addTearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });
  tester.view.physicalSize = surface;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  SharedPreferences.setMockInitialValues({
    'setup_complete': true,
    'selected_car': 'car_work',
    'pro_unlocked': proUnlocked,
    'language_preference': 'japanese',
    'theme_preference': 'dark',
    'unit_preference': 'metric',
    'cars': jsonEncode([
      {'id': 'car_work', 'name': '仕事用', 'model': 'Prius'},
    ]),
    'fuel_records': jsonEncode(records),
  });
  await tester.pumpWidget(const KyuuyuChoApp());
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}
