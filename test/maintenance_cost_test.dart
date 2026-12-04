import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kyuuyu_cho/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

MaintenanceCost _cost({
  required int amountYen,
  required DateTime startDate,
  CostRecurrence recurrence = CostRecurrence.once,
  MaintenanceKind kind = MaintenanceKind.insurance,
  String carId = 'car_work',
}) {
  return MaintenanceCost(
    id: 'cost_$amountYen',
    carId: carId,
    kind: kind,
    amountYen: amountYen,
    startDate: startDate,
    recurrence: recurrence,
  );
}

void main() {
  test('monthly and one-off costs count only inside the period', () {
    final now = DateTime(2026, 12, 3);
    final insurance = _cost(
      amountYen: 10000,
      startDate: DateTime(2026, 1, 1),
      recurrence: CostRecurrence.monthly,
    );
    final inspection = _cost(
      amountYen: 50000,
      startDate: DateTime(2026, 12, 1),
      kind: MaintenanceKind.inspection,
    );
    final oldTax = _cost(
      amountYen: 30000,
      startDate: DateTime(2025, 6, 15),
      recurrence: CostRecurrence.yearly,
      kind: MaintenanceKind.tax,
    );

    expect(
      maintenanceOccurrencesInPeriod(insurance, SpendPeriod.year, now),
      12,
    );
    expect(maintenanceAmountInPeriod(insurance, SpendPeriod.year, now), 120000);
    expect(
      maintenanceOccurrencesInPeriod(insurance, SpendPeriod.month, now),
      1,
    );
    expect(
      maintenanceOccurrencesInPeriod(inspection, SpendPeriod.month, now),
      1,
    );
    expect(
      maintenanceOccurrencesInPeriod(inspection, SpendPeriod.year, now),
      1,
    );
    expect(maintenanceOccurrencesInPeriod(oldTax, SpendPeriod.year, now), 1);
    expect(maintenanceOccurrencesInPeriod(oldTax, SpendPeriod.month, now), 0);
    expect(maintenanceOccurrencesInPeriod(oldTax, SpendPeriod.all, now), 2);

    final day31 = _cost(
      amountYen: 1000,
      startDate: DateTime(2026, 1, 31),
      recurrence: CostRecurrence.monthly,
    );
    expect(
      maintenanceOccurrencesInPeriod(
        day31,
        SpendPeriod.month,
        DateTime(2026, 2, 10),
      ),
      1,
    );
    expect(maintenanceOccurrencesInPeriod(day31, SpendPeriod.year, now), 12);

    final openEnded = _cost(
      amountYen: 1000,
      startDate: DateTime(2026, 1, 1),
      recurrence: CostRecurrence.monthly,
    );
    expect(maintenanceOccurrencesInPeriod(openEnded, SpendPeriod.all, now), 12);
    final throughNextYear = MaintenanceCost(
      id: 'next',
      carId: 'car_work',
      kind: MaintenanceKind.insurance,
      amountYen: 1000,
      startDate: DateTime(2026, 1, 1),
      recurrence: CostRecurrence.monthly,
      endDate: DateTime(2027, 1, 31),
    );
    expect(
      maintenanceOccurrencesInPeriod(throughNextYear, SpendPeriod.all, now),
      13,
    );
    expect(
      maintenanceOccurrencesInPeriod(throughNextYear, SpendPeriod.year, now),
      12,
    );
  });

  test('a month total is that month fuel plus running-cost occurrences', () {
    final now = DateTime(2026, 12, 3);
    final fuel = [
      FuelRecord(
        carName: '仕事用',
        date: DateTime(2026, 12, 2),
        odometerKm: 1,
        liters: 10,
        amountYen: 10000,
        isFullTank: true,
        expenseCategory: ExpenseCategory.business,
        businessUsePercent: 100,
      ),
    ];
    final costs = [
      _cost(
        amountYen: 10000,
        startDate: DateTime(2026, 1, 1),
        recurrence: CostRecurrence.monthly,
      ),
      _cost(
        amountYen: 50000,
        startDate: DateTime(2026, 12, 1),
        kind: MaintenanceKind.inspection,
      ),
    ];
    final months = monthCategoryTotalsOf(
      fuel,
      SpendPeriod.year,
      now,
      maintenance: costs,
    );
    expect(months, hasLength(12));
    expect(months[11].fuelYen, 10000);
    expect(months[11].businessYen, 10000);
    expect(months[11].maintenanceYen, 60000);
    expect(months[11].totalYen, 70000);
    expect(months[0].maintenanceYen, 10000);
    expect(months[0].fuelYen, 0);
    expect(months[0].totalYen, 10000);
    expect(months.fold<int>(0, (sum, month) => sum + month.totalYen), 180000);
  });

  test('an open-ended cost does not spill into next year', () {
    final now = DateTime(2026, 12, 3);
    final nextYearFuel = FuelRecord(
      carName: '仕事用',
      date: DateTime(2027, 1, 4),
      odometerKm: 2,
      liters: 10,
      amountYen: 4000,
      isFullTank: true,
    );
    final openEnded = _cost(
      amountYen: 10000,
      startDate: DateTime(2025, 6, 1),
      recurrence: CostRecurrence.monthly,
    );
    final months = monthCategoryTotalsOf(
      [nextYearFuel],
      SpendPeriod.all,
      now,
      maintenance: [openEnded],
    );
    final nextJanuary = months.singleWhere(
      (month) => month.year == 2027 && month.month == 1,
    );
    expect(nextJanuary.fuelYen, 4000);
    expect(nextJanuary.maintenanceYen, 0);
    expect(nextJanuary.totalYen, 4000);
    final thisYearMaintenance = months
        .where((month) => month.year == 2026)
        .fold<int>(0, (sum, month) => sum + month.maintenanceYen);
    final lastYearMaintenance = months
        .where((month) => month.year == 2025)
        .fold<int>(0, (sum, month) => sum + month.maintenanceYen);
    expect(lastYearMaintenance, 70000);
    expect(thisYearMaintenance, 120000);

    final bounded = MaintenanceCost(
      id: 'bounded',
      carId: 'car_work',
      kind: MaintenanceKind.insurance,
      amountYen: 10000,
      startDate: DateTime(2026, 1, 1),
      recurrence: CostRecurrence.monthly,
      endDate: DateTime(2027, 1, 31),
    );
    final extended = monthCategoryTotalsOf(
      [nextYearFuel],
      SpendPeriod.all,
      now,
      maintenance: [bounded],
    );
    final covered = extended.singleWhere(
      (month) => month.year == 2027 && month.month == 1,
    );
    expect(covered.maintenanceYen, 10000);
    expect(covered.totalYen, 14000);
    expect(extended.where((month) => month.year == 2028), isEmpty);
  });

  test('maintenance csv keeps the old columns and appends end_date', () {
    final now = DateTime(2026, 12, 3);
    final openEnded = _cost(
      amountYen: 10000,
      startDate: DateTime(2026, 1, 1),
      recurrence: CostRecurrence.monthly,
    );
    final bounded = MaintenanceCost(
      id: 'bounded',
      carId: 'car_work',
      kind: MaintenanceKind.inspection,
      amountYen: 50000,
      startDate: DateTime(2026, 12, 1),
      endDate: DateTime(2027, 1, 31),
    );
    final rows = maintenanceCsvRows([openEnded, bounded], now);
    expect(rows.first.last, 'end_date');
    expect(rows.first.length, 13);
    expect(rows[1][5], '2026-01-01');
    expect(rows[1].last, '');
    expect(rows[2].last, '2027-01-31');
  });

  test('old fuel backups without maintenance still load', () {
    final records = [
      FuelRecord.fromJson({
        'carName': '仕事用',
        'date': '2026-05-01T00:00:00.000',
        'amountYen': 7200,
      }),
    ];
    final costs = maintenanceCostsFromJsonList(null);

    expect(records.single.expenseCategory, ExpenseCategory.personal);
    expect(records.single.amountYen, 7200);
    expect(costs, isEmpty);

    final restored = maintenanceCostsFromJsonList([
      {
        'id': 'cost_1',
        'carId': 'car_work',
        'kind': 'parking',
        'amountYen': 8000,
        'startDate': '2026-03-01T00:00:00.000',
        'recurrence': 'monthly',
      },
    ]);
    expect(restored.single.kind, MaintenanceKind.parking);
    expect(restored.single.expenseCategory, ExpenseCategory.personal);
    expect(restored.single.endDate, isNull);
    expect(
      MaintenanceCost.fromJson({
        ...restored.single.toJson(),
        'endDate': '2027-01-31T00:00:00.000',
      }).endDate,
      DateTime(2027, 1, 31),
    );
    expect(
      MaintenanceCost.fromJson({
        'carId': 'car_work',
        'kind': 'garage',
        'amountYen': 1,
        'startDate': '2026-01-01',
      }).kind,
      MaintenanceKind.other,
    );
  });

  testWidgets('adding, editing, and deleting a running cost updates totals', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const channel = MethodChannel('jp.ayato.kyuuyuCho/pdf_report');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'documentsDirectoryPath') return '/tmp';
          return null;
        });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });
    final now = DateTime.now();
    SharedPreferences.setMockInitialValues({
      'setup_complete': true,
      'selected_car': 'car_work',
      'pro_unlocked': true,
      'language_preference': 'japanese',
      'theme_preference': 'dark',
      'unit_preference': 'metric',
      'cars': jsonEncode([
        {'id': 'car_work', 'name': '仕事用', 'model': 'Prius'},
      ]),
      'fuel_records': jsonEncode([
        {
          'carId': 'car_work',
          'carName': '仕事用 / Prius',
          'date': DateTime(now.year, now.month, now.day).toIso8601String(),
          'odometerKm': 1000,
          'liters': 10,
          'amountYen': 10000,
          'isFullTank': true,
          'hasReceipt': false,
          'memo': '',
          'expenseCategory': 'business',
          'businessUsePercent': 100,
        },
      ]),
    });

    await tester.pumpWidget(const KyuuyuChoApp());
    await tester.pumpAndSettle();
    expect(find.text('維持費はまだありません'), findsOneWidget);

    await tester.tap(find.text('維持費を追加'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '10000');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();

    final added = MaintenanceCost(
      id: 'preview',
      carId: 'car_work',
      kind: MaintenanceKind.insurance,
      amountYen: 10000,
      startDate: DateTime(now.year, now.month, now.day),
      recurrence: CostRecurrence.monthly,
    );
    final yearAmount = maintenanceAmountInPeriod(added, SpendPeriod.year, now);
    expect(find.text('保険'), findsWidgets);
    expect(find.text('¥${_grouped(yearAmount)}'), findsWidgets);

    await tester.tap(find.text('保険').first);
    await tester.pumpAndSettle();
    expect(find.textContaining('×'), findsOneWidget);
    await tester.tap(find.textContaining('毎月'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '20000');
    await tester.tap(find.text('保存'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    final edited = MaintenanceCost(
      id: 'preview',
      carId: 'car_work',
      kind: MaintenanceKind.insurance,
      amountYen: 20000,
      startDate: DateTime(now.year, now.month, now.day),
      recurrence: CostRecurrence.monthly,
    );
    final editedYear = maintenanceAmountInPeriod(edited, SpendPeriod.year, now);
    expect(find.text('¥${_grouped(editedYear)}'), findsWidgets);

    await tester.tap(find.text('保険').first);
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('毎月'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('削除する'));
    await tester.pumpAndSettle();
    expect(find.text('維持費はまだありません'), findsOneWidget);
  });

  testWidgets('month totals open the fuel and running costs behind them', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const channel = MethodChannel('jp.ayato.kyuuyuCho/pdf_report');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'documentsDirectoryPath') return '/tmp';
          return null;
        });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });
    final now = DateTime.now();
    SharedPreferences.setMockInitialValues({
      'setup_complete': true,
      'selected_car': 'car_work',
      'pro_unlocked': false,
      'language_preference': 'japanese',
      'theme_preference': 'dark',
      'unit_preference': 'metric',
      'cars': jsonEncode([
        {'id': 'car_work', 'name': '仕事用', 'model': 'Prius'},
      ]),
      'fuel_records': jsonEncode([
        {
          'carId': 'car_work',
          'carName': '仕事用',
          'date': DateTime(now.year, now.month, now.day).toIso8601String(),
          'odometerKm': 1000,
          'liters': 10,
          'amountYen': 10000,
          'isFullTank': true,
          'hasReceipt': true,
          'memo': '',
          'expenseCategory': 'business',
          'businessUsePercent': 100,
        },
      ]),
      'maintenance_costs': jsonEncode([
        {
          'id': 'cost_insurance',
          'carId': 'car_work',
          'kind': 'insurance',
          'amountYen': 10000,
          'startDate': DateTime(now.year, 1, 1).toIso8601String(),
          'recurrence': 'monthly',
        },
        {
          'id': 'cost_inspection',
          'carId': 'car_work',
          'kind': 'inspection',
          'amountYen': 50000,
          'startDate': DateTime(now.year, now.month, 1).toIso8601String(),
          'recurrence': 'once',
        },
      ]),
    });

    await tester.pumpWidget(const KyuuyuChoApp());
    await tester.pumpAndSettle();

    final monthTotal = 10000 + 10000 + 50000;
    expect(find.text('¥${_grouped(monthTotal)}'), findsWidgets);
    await tester.tap(find.text('今月').first);
    await tester.pumpAndSettle();
    expect(find.text('保険'), findsOneWidget);
    expect(find.text('車検・整備'), findsOneWidget);
    expect(find.textContaining('経費'), findsWidgets);

    await tester.tap(find.textContaining('経費').first);
    await tester.pumpAndSettle();
    expect(find.text('給油記録を編集'), findsOneWidget);
    expect(find.text('按分'), findsNothing);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.insert_chart_outlined));
    await tester.pumpAndSettle();
    final monthLabel = '${now.month}月';
    await tester.scrollUntilVisible(find.text(monthLabel), 240);
    expect(find.text('¥${_grouped(monthTotal)}'), findsWidgets);
    expect(find.textContaining('保険'), findsWidgets);
    await tester.tap(find.text(monthLabel));
    await tester.pumpAndSettle();
    expect(find.text('車検・整備'), findsOneWidget);
    expect(find.text('¥${_grouped(monthTotal)}'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('すべて'), -240);
    await tester.tap(find.text('すべて'));
    await tester.pumpAndSettle();
    expect(find.textContaining('今年の12月31日まで'), findsOneWidget);
  });

  testWidgets('efficiency, receipts, and the vehicle editor open records', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(900, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const channel = MethodChannel('jp.ayato.kyuuyuCho/pdf_report');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'documentsDirectoryPath') return '/tmp';
          return null;
        });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });
    final now = DateTime.now();
    SharedPreferences.setMockInitialValues({
      'setup_complete': true,
      'selected_car': 'car_work',
      'pro_unlocked': false,
      'language_preference': 'japanese',
      'theme_preference': 'dark',
      'unit_preference': 'metric',
      'cars': jsonEncode([
        {'id': 'car_work', 'name': '仕事用', 'model': 'Prius'},
        {'id': 'car_other', 'name': '私用', 'model': 'Fit'},
      ]),
      'fuel_records': jsonEncode([
        {
          'carId': 'car_work',
          'carName': '仕事用',
          'date': DateTime(now.year, now.month, 1).toIso8601String(),
          'odometerKm': 1000,
          'liters': 10,
          'amountYen': 3000,
          'isFullTank': true,
          'hasReceipt': true,
          'expenseCategory': 'business',
          'businessUsePercent': 100,
        },
        {
          'carId': 'car_work',
          'carName': '仕事用',
          'date': DateTime(now.year, now.month, 2).toIso8601String(),
          'odometerKm': 1100,
          'liters': 8,
          'amountYen': 7000,
          'isFullTank': true,
          'hasReceipt': false,
          'expenseCategory': 'business',
          'businessUsePercent': 100,
        },
      ]),
    });

    await tester.pumpWidget(const KyuuyuChoApp());
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.keyboard_arrow_down), findsWidgets);
    await tester.tap(find.byIcon(Icons.edit_outlined));
    await tester.pumpAndSettle();
    expect(find.text('車両を編集'), findsOneWidget);
    Navigator.of(tester.element(find.text('車両を編集'))).pop();
    await tester.pumpAndSettle();
    expect(find.text('仕事用'), findsWidgets);

    await tester.tap(find.text('レシート').first);
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('¥3,000'));
    await tester.pumpAndSettle();
    expect(find.text('給油記録を編集'), findsOneWidget);
    await tester.tap(find.text('給油記録を編集'));
    await tester.pumpAndSettle();
    expect(find.text('按分'), findsNothing);
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();

    await tester.tap(find.text('平均燃費'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('平均'));
    await tester.pumpAndSettle();
    expect(find.text('¥3,000'), findsOneWidget);
    expect(find.text('¥7,000'), findsOneWidget);
    await tester.tap(find.text('¥7,000'));
    await tester.pumpAndSettle();
    expect(find.text('給油記録を編集'), findsOneWidget);
  });
}

String _grouped(int amount) {
  final text = amount.toString();
  final buffer = StringBuffer();
  for (var index = 0; index < text.length; index += 1) {
    final fromEnd = text.length - index;
    if (index > 0 && fromEnd % 3 == 0) {
      buffer.write(',');
    }
    buffer.write(text[index]);
  }
  return buffer.toString();
}
