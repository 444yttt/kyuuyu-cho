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
