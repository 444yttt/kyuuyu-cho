import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kyuuyu_cho/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('jp.ayato.kyuuyuCho/pdf_report');

  setUp(() {
    SharedPreferences.setMockInitialValues({
      'setup_complete': true,
      'selected_car': 'car_1',
      'pro_unlocked': false,
      'cars':
          '[{"id":"car_1","name":"レンジローバー","model":"Land Rover Range Rover"}]',
      'fuel_records':
          '[{"carId":"car_1","carName":"レンジローバー / Land Rover Range Rover","date":"2026-05-01T00:00:00.000","odometerKm":10000,"liters":40.0,"amountYen":7200,"isFullTank":true,"hasReceipt":false,"memo":"","expenseCategory":"personal","businessUsePercent":0},{"carId":"car_1","carName":"レンジローバー / Land Rover Range Rover","date":"2026-05-08T00:00:00.000","odometerKm":10440,"liters":40.0,"amountYen":7200,"isFullTank":true,"hasReceipt":false,"memo":"","expenseCategory":"personal","businessUsePercent":0}]',
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          if (call.method == 'documentsDirectoryPath') {
            return '/tmp';
          }
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  testWidgets('shows the fuel log home screen and efficiency detail', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const KyuuyuChoApp());
    await tester.pumpAndSettle();

    expect(find.text('KYUYUCHO'), findsOneWidget);
    expect(find.text('平均燃費'), findsOneWidget);
    expect(find.text('今年'), findsWidgets);
    expect(find.text('今年の給油履歴'), findsOneWidget);

    await tester.tap(find.text('平均燃費'));
    await tester.pumpAndSettle();

    expect(find.text('燃費'), findsOneWidget);
    expect(find.text('推移'), findsOneWidget);
    expect(find.text('ベスト'), findsOneWidget);
  });
}
