import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:csv/csv.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const KyuuyuChoApp());
}

@immutable
class _AppPalette {
  const _AppPalette({
    required this.brightness,
    required this.luxuryBlack,
    required this.surface,
    required this.panel,
    required this.panelSoft,
    required this.ink,
    required this.muted,
    required this.line,
    required this.blue,
    required this.onAccent,
    required this.deepSlate,
    required this.goldAccent,
    required this.deepRed,
  });

  final Brightness brightness;
  final Color luxuryBlack;
  final Color surface;
  final Color panel;
  final Color panelSoft;
  final Color ink;
  final Color muted;
  final Color line;
  final Color blue;
  final Color onAccent;
  final Color deepSlate;
  final Color goldAccent;
  final Color deepRed;
}

const _darkPalette = _AppPalette(
  brightness: Brightness.dark,
  luxuryBlack: Color(0xFF020807),
  surface: Color(0xFF07110E),
  panel: Color(0xFF0E1A17),
  panelSoft: Color(0xFF14231F),
  ink: Color(0xFFF5F8F4),
  muted: Color(0xFFA8B8B3),
  line: Color(0xFF253831),
  blue: Color(0xFFC7E3F6),
  onAccent: Color(0xFF06120D),
  deepSlate: Color(0xFF41504A),
  goldAccent: Color(0xFFB3812A),
  deepRed: Color(0xFFA01A1F),
);

const _lightPalette = _AppPalette(
  brightness: Brightness.light,
  luxuryBlack: Color(0xFFF6F9FA),
  surface: Color(0xFFFFFFFF),
  panel: Color(0xFFEEF5F7),
  panelSoft: Color(0xFFE3EDF1),
  ink: Color(0xFF061014),
  muted: Color(0xFF64747A),
  line: Color(0xFFD2E1E6),
  blue: Color(0xFF006B95),
  onAccent: Color(0xFFF8FCFF),
  deepSlate: Color(0xFF76858C),
  goldAccent: Color(0xFFB3812A),
  deepRed: Color(0xFFA01A1F),
);

Color _luxuryBlack = _darkPalette.luxuryBlack;
Color _surface = _darkPalette.surface;
Color _panel = _darkPalette.panel;
Color _panelSoft = _darkPalette.panelSoft;
Color _ink = _darkPalette.ink;
Color _muted = _darkPalette.muted;
Color _line = _darkPalette.line;
Color _blue = _darkPalette.blue;
Color _onAccent = _darkPalette.onAccent;
Color _deepSlate = _darkPalette.deepSlate;
Color _goldAccent = _darkPalette.goldAccent;
Color _deepRed = _darkPalette.deepRed;
Brightness _activeBrightness = Brightness.dark;
const _bodyFont = 'ElmsSans';
const _displayFont = 'ElmsSans';

TextStyle _appTextStyle(
  BuildContext context, {
  required Color color,
  double? fontSize,
  FontWeight? fontWeight,
}) {
  return DefaultTextStyle.of(context).style.copyWith(
    color: color,
    fontSize: fontSize,
    fontWeight: fontWeight,
    fontFamily: _bodyFont,
    fontFamilyFallback: const [
      'Hiragino Sans',
      'Hiragino Kaku Gothic ProN',
      'Hiragino Sans GB',
    ],
  );
}

const double _space4 = 4;
const double _space8 = 8;
const double _space12 = 12;
const double _space16 = 16;
const double _space20 = 20;
const double _space24 = 24;
const double _space28 = 28;
const double _screenPadding = _space20;
const double _tileGap = 10;
const double _sectionGap = 26;
const double _cardPadding = _space16;
const double _headerIndicatorGap = 16;
const double _vehicleHeaderTopGap = _space20;
const double _recordSheetTopPadding = _space28;
const double _recordSheetBottomPadding = 44;
const double _radiusSm = 8;
const double _radiusPill = 999;
const _recordsKey = 'fuel_records';
const _carsKey = 'cars';
const _maintenanceKey = 'maintenance_costs';
const _selectedCarKey = 'selected_car';
const _setupCompleteKey = 'setup_complete';
const _proUnlockedKey = 'pro_unlocked';
const _themePreferenceKey = 'theme_preference';
const _languagePreferenceKey = 'language_preference';
const _unitPreferenceKey = 'unit_preference';
const _backupVersion = 2;
const _proProductId = 'jp.ayato.kyuuyuCho.pro';
String? _documentsDirectoryPath;
Locale _activeLocale = const Locale('ja', 'JP');
_MeasurementSystem _activeMeasurementSystem = _MeasurementSystem.metric;

enum _TapHaptic { selection, light, medium }

void _playTapHaptic(_TapHaptic haptic) {
  switch (haptic) {
    case _TapHaptic.selection:
      HapticFeedback.selectionClick();
    case _TapHaptic.light:
      HapticFeedback.lightImpact();
    case _TapHaptic.medium:
      HapticFeedback.mediumImpact();
  }
}

void _applyAppPalette(Brightness brightness) {
  final palette = brightness == Brightness.light ? _lightPalette : _darkPalette;
  _activeBrightness = brightness;
  _luxuryBlack = palette.luxuryBlack;
  _surface = palette.surface;
  _panel = palette.panel;
  _panelSoft = palette.panelSoft;
  _ink = palette.ink;
  _muted = palette.muted;
  _line = palette.line;
  _blue = palette.blue;
  _onAccent = palette.onAccent;
  _deepSlate = palette.deepSlate;
  _goldAccent = palette.goldAccent;
  _deepRed = palette.deepRed;
}

bool get _isLightMode => _activeBrightness == Brightness.light;

Color _shadowColor(double alpha) =>
    (_isLightMode ? const Color(0xFF0C2A36) : const Color(0xFF000000))
        .withValues(alpha: alpha);

Color get _dangerSurface =>
    _isLightMode ? const Color(0xFFFFEAEC) : const Color(0xFF281113);

Color get _dangerLine =>
    _isLightMode ? const Color(0xFFE7B4B8) : const Color(0xFF5B1A1E);

Color get _dangerForeground => _isLightMode ? const Color(0xFFFFFFFF) : _ink;

Color get _photoChipBackground =>
    _isLightMode ? const Color(0xEEFFFFFF) : const Color(0xB8000000);

Color get _photoChipForeground => _isLightMode ? const Color(0xFF061014) : _ink;

List<Color> get _recordButtonGradientColors => _isLightMode
    ? const [Color(0xFF0088B8), Color(0xFF006B95)]
    : [const Color(0xFFEAF7FF), _blue];

Color get _recordButtonBorderColor =>
    _isLightMode ? const Color(0xFFD9F1FA) : const Color(0xFFF8FCFF);

enum AppLanguagePreference {
  system,
  japanese,
  english;

  Locale? get locale {
    return switch (this) {
      AppLanguagePreference.system => null,
      AppLanguagePreference.japanese => const Locale('ja', 'JP'),
      AppLanguagePreference.english => const Locale('en', 'US'),
    };
  }

  Locale effectiveLocale(Locale platformLocale) {
    if (this != AppLanguagePreference.system) {
      return locale!;
    }
    return platformLocale.languageCode == 'ja'
        ? const Locale('ja', 'JP')
        : const Locale('en', 'US');
  }

  String get label {
    return switch (this) {
      AppLanguagePreference.system => _strings.systemSetting,
      AppLanguagePreference.japanese => _strings.japanese,
      AppLanguagePreference.english => _strings.english,
    };
  }

  String get subtitle {
    return switch (this) {
      AppLanguagePreference.system => _strings.languageSystemSubtitle,
      AppLanguagePreference.japanese => _strings.japaneseSubtitle,
      AppLanguagePreference.english => _strings.englishSubtitle,
    };
  }

  static AppLanguagePreference fromStoredValue(String? value) {
    return AppLanguagePreference.values.firstWhere(
      (preference) => preference.name == value,
      orElse: () => AppLanguagePreference.japanese,
    );
  }
}

enum AppUnitPreference {
  system,
  metric,
  us;

  _MeasurementSystem _effectiveSystem(Locale locale) {
    return switch (this) {
      AppUnitPreference.system =>
        locale.countryCode == 'US'
            ? _MeasurementSystem.us
            : _MeasurementSystem.metric,
      AppUnitPreference.metric => _MeasurementSystem.metric,
      AppUnitPreference.us => _MeasurementSystem.us,
    };
  }

  String get label {
    return switch (this) {
      AppUnitPreference.system => _strings.systemSetting,
      AppUnitPreference.metric => _strings.metricUnits,
      AppUnitPreference.us => _strings.usUnits,
    };
  }

  String get subtitle {
    return switch (this) {
      AppUnitPreference.system => _strings.unitSystemSubtitle,
      AppUnitPreference.metric => _strings.metricUnitsSubtitle,
      AppUnitPreference.us => _strings.usUnitsSubtitle,
    };
  }

  static AppUnitPreference fromStoredValue(String? value) {
    return AppUnitPreference.values.firstWhere(
      (preference) => preference.name == value,
      orElse: () => AppUnitPreference.system,
    );
  }
}

enum _MeasurementSystem { metric, us }

class _AppStrings {
  const _AppStrings(this.isJapanese);

  final bool isJapanese;

  String get appTitle => isJapanese ? '給油帳' : 'Fuel Log';
  String get systemSetting => isJapanese ? 'システム設定' : 'System';
  String get japanese => isJapanese ? '日本語' : 'Japanese';
  String get english => isJapanese ? '英語' : 'English';
  String get languageSystemSubtitle =>
      isJapanese ? '端末の言語設定に合わせます' : 'Follow the device language';
  String get japaneseSubtitle =>
      isJapanese ? '日本語で表示します' : 'Display in Japanese';
  String get englishSubtitle => isJapanese ? '英語で表示します' : 'Display in English';
  String get unitSystemSubtitle =>
      isJapanese ? '地域設定に合わせて単位を切り替えます' : 'Follow regional units';
  String get metricUnits => isJapanese ? 'メートル法' : 'Metric';
  String get metricUnitsSubtitle =>
      isJapanese ? 'km・L・km/Lで表示します' : 'Show km, L, and km/L';
  String get usUnits => isJapanese ? '米国単位' : 'US';
  String get usUnitsSubtitle =>
      isJapanese ? 'mile・gal・mpgで表示します' : 'Show mi, gal, and mpg';
  String get themeSystemSubtitle =>
      isJapanese ? '端末の外観設定に合わせます' : 'Follow the device appearance';
  String get themeDarkSubtitle =>
      isJapanese ? '黒基調の表示を固定します' : 'Always use dark appearance';
  String get themeLightSubtitle =>
      isJapanese ? '明るい表示を固定します' : 'Always use light appearance';
  String get dark => isJapanese ? 'ダーク' : 'Dark';
  String get light => isJapanese ? 'ライト' : 'Light';
  String get language => isJapanese ? '言語' : 'Language';
  String get units => isJapanese ? '単位' : 'Units';
  String get settings => isJapanese ? '設定' : 'Settings';
  String get display => isJapanese ? '表示' : 'Display';
  String get displayMode => isJapanese ? '表示モード' : 'Appearance';
  String get noFuelRecordsForCar =>
      isJapanese ? 'この車の給油記録はまだありません' : 'No fuel records for this vehicle yet';
  String get latestFuel => isJapanese ? '最終給油' : 'Last fill-up';
  String get averageEfficiency => isJapanese ? '平均燃費' : 'Average';
  String get totalVolume => isJapanese ? '総給油量' : 'Total fuel';
  String get showEfficiencyDetail =>
      isJapanese ? '燃費詳細を表示' : 'View efficiency detail';
  String get includesReference => isJapanese ? '参考含む' : 'Includes reference';
  String get fullTankMethod => isJapanese ? '満タン法' : 'Full-tank';
  String get reference => isJapanese ? '参考' : 'Reference';
  String get thisMonth => isJapanese ? '今月' : 'Month';
  String get thisYear => isJapanese ? '今年' : 'Year';
  String get receipts => isJapanese ? 'レシート' : 'Receipts';
  String receiptCount(int count) => isJapanese ? '$count件' : '$count';
  String get waitingCalculation => isJapanese ? '計算待ち' : 'Waiting';
  String get receiptSaved => isJapanese ? 'レシート保存済み' : 'Receipt saved';
  String get noReceipt => isJapanese ? 'レシートなし' : 'No receipt';
  String get noSavedReceipts =>
      isJapanese ? '保存済みレシートはまだありません' : 'No saved receipts yet';
  String get fuelHistory => isJapanese ? '給油履歴' : 'Fuel history';
  String get historyThisMonth =>
      isJapanese ? '今月の給油履歴' : 'This month’s history';
  String get historyThisYear => isJapanese ? '今年の給油履歴' : 'This year’s history';
  String noRecordsInPeriod(String period) =>
      isJapanese ? '$periodの給油記録はありません' : 'No fuel records in $period';
  String get maintenance => isJapanese ? '維持費' : 'Running costs';
  String get addMaintenance => isJapanese ? '維持費を追加' : 'Add running cost';
  String get editMaintenance => isJapanese ? '維持費を編集' : 'Edit running cost';
  String get noMaintenanceItems =>
      isJapanese ? '維持費はまだありません' : 'No running costs yet';
  String get fuelPlusMaintenance =>
      isJapanese ? '給油と維持費の合計' : 'Fuel plus running costs';
  String get fuelCost => isJapanese ? '給油' : 'Fuel';
  String get once => isJapanese ? '一回' : 'One-off';
  String get everyMonth => isJapanese ? '毎月' : 'Monthly';
  String get everyYear => isJapanese ? '毎年' : 'Yearly';
  String get taxCost => isJapanese ? '税金' : 'Tax';
  String get insurance => isJapanese ? '保険' : 'Insurance';
  String get parking => isJapanese ? '駐車場' : 'Parking';
  String get loan => isJapanese ? 'ローン' : 'Loan';
  String get inspection => isJapanese ? '車検・整備' : 'Inspection';
  String get toll => isJapanese ? '高速料金' : 'Tolls';
  String get otherCost => isJapanese ? 'その他' : 'Other';
  String get maintenanceKind => isJapanese ? '種類' : 'Type';
  String get recurrence => isJapanese ? '繰り返し' : 'Repeats';
  String get firstDate => isJapanese ? '初回の日付' : 'First date';
  String get perOccurrence => isJapanese ? '1回あたり' : 'Each time';
  String occurrenceTimes(int count) => isJapanese ? '$count回' : '$count times';
  String timesAmount(int each, int count) => '${_formatYen(each)} × $count';
  String get fuelEfficiency => isJapanese ? '燃費' : 'Efficiency';
  String get average => isJapanese ? '平均' : 'Average';
  String get previous => isJapanese ? '前回' : 'Previous';
  String get best => isJapanese ? 'ベスト' : 'Best';
  String get trend => isJapanese ? '推移' : 'Trend';
  String fullTankReferenceCount(int fullTank, int reference) {
    return isJapanese
        ? '満タン法 $fullTank ・ 参考 $reference'
        : 'Full-tank $fullTank ・ Reference $reference';
  }

  String get efficiencyEmptyHint => isJapanese
      ? 'ODOが異なる記録が2件以上あると表示します'
      : 'Shown after two records with different ODO readings';
  String get efficiencyRuleNote => isJapanese
      ? '満タン同士の記録は満タン法、それ以外は給油量から算出した参考燃費として扱います。'
      : 'Full-to-full records use the full-tank method. Others are saved as reference efficiency.';
  String get recordsByFill => isJapanese ? '記録別' : 'By record';
  String get noEfficiencyRecords => isJapanese
      ? '燃費を計算できる記録がありません'
      : 'No records can calculate efficiency yet';
  String get summary => isJapanese ? '集計' : 'Stats';
  String get monthlyFuelCost => isJapanese ? '月別の費用' : 'Monthly cost';
  String get endDate => isJapanese ? '終了日' : 'End date';
  String get noEndDate => isJapanese ? 'なし（今年末まで）' : 'None (through this year)';
  String get clearEndDate => isJapanese ? '終了日を消す' : 'Clear end date';
  String get openEndedRule => isJapanese
      ? '終了日がない繰り返しは、今年の12月31日まで数えます。翌年も入れるときは終了日を指定してください。'
      : 'Repeating costs without an end date are counted through December 31 of this year. Set an end date to include a later year.';
  String get byVehicle => isJapanese ? '車両別' : 'By vehicle';
  String get recordCount => isJapanese ? '記録件数' : 'Records';
  String get totalCost => isJapanese ? '総額' : 'Total';
  String get noModel => isJapanese ? '車種未設定' : 'No model';
  String recordTimes(int count) => isJapanese ? '$count回' : '$count records';
  String count(int count) => isJapanese ? '$count件' : '$count';
  String get close => isJapanese ? '閉じる' : 'Close';
  String get selectLanguage => isJapanese ? '言語を選択' : 'Select language';
  String get selectUnits => isJapanese ? '単位を選択' : 'Select units';
  String get odometer => isJapanese ? 'オドメーター' : 'Odometer';
  String get fuelAmount => isJapanese ? '給油量' : 'Fuel';
  String get amount => isJapanese ? '金額' : 'Amount';
  String get date => isJapanese ? '日付' : 'Date';
  String get vehicle => isJapanese ? '車両' : 'Vehicle';
  String get note => isJapanese ? 'メモ' : 'Note';
  String get personal => isJapanese ? '個人' : 'Personal';
  String get business => isJapanese ? '経費' : 'Business';
  String get split => isJapanese ? '按分' : 'Split';
  String get fullTank => isJapanese ? '満タン' : 'Full tank';
  String get fullTankSubtitle =>
      isJapanese ? '満タン法で計算' : 'Use full-tank method';
  String get referenceFuelSubtitle =>
      isJapanese ? '参考燃費で記録' : 'Save as reference efficiency';
  String get attachReceipt => isJapanese ? '写真を添付' : 'Attach photo';
  String get receiptSavedShort => isJapanese ? '写真を保存済み' : 'Photo saved';
  String get recordFuel => isJapanese ? '給油を記録' : 'Add fuel';
  String get editFuelRecord => isJapanese ? '給油記録を編集' : 'Edit fuel record';
  String get noAmount => isJapanese ? '金額未入力' : 'No amount';
  String get vsPrevious => isJapanese ? '前回比' : 'vs previous';
  String get quickInputHint =>
      isJapanese ? 'レシートを見ながら10秒で入力' : 'Enter it quickly from the receipt';
  String get save => isJapanese ? '保存' : 'Save';
  String get add => isJapanese ? '追加する' : 'Add';
  String get saveAction => isJapanese ? '保存する' : 'Save';
  String get deleteAction => isJapanese ? '削除する' : 'Delete';
  String get cancel => isJapanese ? 'キャンセル' : 'Cancel';
  String get selectVehicle => isJapanese ? '車両を選択' : 'Select vehicle';
  String get selectDate => isJapanese ? '日付を選択' : 'Select date';
  String get selectPhoto => isJapanese ? '写真を選択' : 'Select photo';
  String get takePhoto => isJapanese ? '写真を撮る' : 'Take photo';
  String get choosePhoto => isJapanese ? '写真から選ぶ' : 'Choose from photos';
  String get adjustPhoto => isJapanese ? '写真を調整' : 'Adjust photo';
  String get done => isJapanese ? '決定' : 'Done';
  String get topVehicle => isJapanese ? 'トップに表示する車' : 'Home vehicle';
  String get newRecordHint => isJapanese ? '新規記録はこちら' : 'New record';
  String get firstFuelRecordPrompt =>
      isJapanese ? '最初の給油記録を追加してください' : 'Add your first fuel record';
  String get vehicles => isJapanese ? '車両' : 'Vehicles';
  String get addVehicle => isJapanese ? '車両を追加' : 'Add vehicle';
  String get editVehicle => isJapanese ? '車両を編集' : 'Edit vehicle';
  String get addFourthVehicle => isJapanese ? '4台目以降を追加' : 'Add more vehicles';
  String get unlockVehicleLimit =>
      isJapanese ? 'Proで車両数の制限を解除' : 'Unlock more vehicles with Pro';
  String get freeThreeVehicles =>
      isJapanese ? '無料で3台まで登録できます' : 'Up to 3 vehicles are free';
  String freeSlot(int index) =>
      isJapanese ? '無料枠 $index/3' : 'Free slot $index/3';
  String get vehicleName => isJapanese ? '車両名' : 'Vehicle name';
  String get vehicleModelGrade => isJapanese ? '車種・グレード' : 'Model / grade';
  String get deleteVehicle => isJapanese ? 'この車両を削除' : 'Delete this vehicle';
  String get atLeastOneVehicle =>
      isJapanese ? '車両は最低1台必要です' : 'At least one vehicle is required';
  String get duplicateVehicle => isJapanese
      ? '同じ車両名と車種・グレードの車両はすでに登録されています'
      : 'A vehicle with the same name and model already exists';
  String get deleteVehicleTitle => isJapanese ? '車両を削除' : 'Delete vehicle';
  String deleteVehicleMessage(int relatedRecordCount) {
    if (relatedRecordCount == 0) {
      return isJapanese ? 'この車両を削除します。' : 'This vehicle will be deleted.';
    }
    return isJapanese
        ? 'この車両と関連する給油記録 $relatedRecordCount件も削除します。この操作は取り消せません。'
        : 'This vehicle and $relatedRecordCount related fuel records will be deleted. This cannot be undone.';
  }

  String get setFirstVehicle =>
      isJapanese ? '最初の車両を設定' : 'Set up your first vehicle';
  String get firstVehicleHint => isJapanese
      ? '車両名だけでも始められます。写真はあとから設定できます。'
      : 'You can start with only a vehicle name. Photos are optional.';
  String get defaultVehicleName => isJapanese ? 'マイカー' : 'My car';
  String get startApp => isJapanese ? '給油帳を始める' : 'Start Fuel Log';
  String get changePhoto => isJapanese ? '写真を変更' : 'Change photo';
  String get setVehiclePhoto => isJapanese ? '車の写真を設定' : 'Set vehicle photo';
  String get optionalPhotoRatio =>
      isJapanese ? '任意・3:2で表示' : 'Optional, shown at 3:2';
  String get taxFiling => isJapanese ? '確定申告' : 'Tax filing';
  String get expenseCategory => isJapanese ? '経費区分' : 'Expense category';
  String get deductibleAmount => isJapanese ? '経費対象額' : 'Deductible amount';
  String get csvExport => isJapanese ? 'CSV出力' : 'CSV export';
  String get pdfReport => isJapanese ? 'PDFレポート' : 'PDF report';
  String get receiptList => isJapanese ? 'レシート一覧' : 'Receipts';
  String get data => isJapanese ? 'データ' : 'Data';
  String get exportBackup => isJapanese ? 'バックアップを書き出す' : 'Export backup';
  String get importBackup => isJapanese ? 'バックアップから復元' : 'Restore from backup';
  String get iCloudSetupGuide =>
      isJapanese ? 'iCloud設定ガイド' : 'iCloud setup guide';
  String get privacy => isJapanese ? 'プライバシー' : 'Privacy';
  String get debug => isJapanese ? 'デバッグ' : 'Debug';
  String get loadSampleData => isJapanese ? 'サンプルデータを読み込み' : 'Load sample data';
  String get resetAllData => isJapanese ? '全データを初期化' : 'Reset all data';
  String get expenseCategoryEnabled => isJapanese
      ? '集計で個人・経費・按分の合計と内訳を確認できます'
      : 'Stats shows personal, business, and split totals';
  String get expenseCategoryLocked => isJapanese
      ? '個人利用は無料、経費管理はPro'
      : 'Personal use is free. Expense management is Pro.';
  String get csvExportReady => isJapanese ? 'ローカルに保存します' : 'Save locally';
  String get csvExportLocked =>
      isJapanese ? '確定申告向けの出力はPro' : 'Tax filing exports are Pro';
  String get pdfReportReady =>
      isJapanese ? '今年の年間レポートを保存' : 'Save this year’s annual report';
  String get pdfReportLocked => isJapanese ? '帳票出力はPro' : 'Reports are Pro';
  String get receiptListReady =>
      isJapanese ? '保存済みレシートを確認' : 'Review saved receipts';
  String get receiptListLocked =>
      isJapanese ? 'レシート管理はPro' : 'Receipt management is Pro';
  String get exportBackupSubtitle => isJapanese
      ? '車両・給油記録・画像を1ファイルに保存'
      : 'Save vehicles, fuel records, and images in one file';
  String get importBackupSubtitle =>
      isJapanese ? '書き出した給油帳バックアップを読み込み' : 'Import an exported backup file';
  String get iCloudSetupSubtitle => isJapanese
      ? 'Apple Developer設定後に純正iCloudへ対応'
      : 'Use native iCloud after Apple Developer setup';
  String get privacySubtitle =>
      isJapanese ? 'ログインなし・自社サーバーなし' : 'No login, no company server';
  String get loadSampleDataSubtitle => isJapanese
      ? 'レンジローバー・296・LMのデモ記録に置き換え'
      : 'Replace with Range Rover, 296, and LM demo records';
  String get resetAllDataSubtitle => isJapanese
      ? '車両・給油記録・Pro状態を初期状態に戻す'
      : 'Reset vehicles, fuel records, and Pro status';
  String get proTitle => isJapanese ? '給油帳 Pro' : 'Fuel Log Pro';
  String get proPitch => isJapanese
      ? '確定申告向けの集計と車両管理を追加します。'
      : 'Adds tax filing summaries and expanded vehicle management.';
  String get proFeatureExpense =>
      isJapanese ? '経費 / 個人 / 按分の区分' : 'Business / personal / split categories';
  String get proFeatureExports =>
      isJapanese ? '年間CSV・PDF出力' : 'Annual CSV and PDF exports';
  String get proFeatureReceipts => isJapanese ? 'レシート一覧' : 'Receipt list';
  String get proFeatureVehicles =>
      isJapanese ? '4台目以降の車両追加' : 'Add a fourth vehicle and beyond';
  String get loadingPrice => isJapanese ? '価格を取得中' : 'Loading price';
  String get proActiveOnDevice =>
      isJapanese ? 'この端末ではProが有効です' : 'Pro is active on this device';
  String get appStoreAvailable =>
      isJapanese ? 'App Storeで購入できます' : 'Available on the App Store';
  String get appStoreConnecting =>
      isJapanese ? 'App Storeへ接続中' : 'Connecting to the App Store';
  String get proActive => isJapanese ? 'Pro有効化済み' : 'Pro active';
  String get processing => isJapanese ? '処理中' : 'Processing';
  String get buyPro => isJapanese ? 'Proを購入' : 'Buy Pro';
  String get restorePurchase => isJapanese ? '購入を復元' : 'Restore purchase';
  String get storeStatusFailed =>
      isJapanese ? '購入状態を取得できませんでした' : 'Could not load purchase status';
  String get appStoreUnavailable =>
      isJapanese ? 'App Storeに接続できません' : 'Could not connect to the App Store';
  String get proProductUnset => isJapanese
      ? 'Pro商品がApp Store Connectで未設定です'
      : 'The Pro product is not configured in App Store Connect';
  String get proProductUnavailable =>
      isJapanese ? 'Pro商品を取得できませんでした' : 'Could not load the Pro product';
  String purchaseStartFailed(Object error) =>
      isJapanese ? '購入を開始できませんでした: $error' : 'Could not start purchase: $error';
  String get restoringPurchases =>
      isJapanese ? '購入情報を復元しています' : 'Restoring purchases';
  String get noPurchasesFound =>
      isJapanese ? '復元できる購入が見つかりませんでした' : 'No restorable purchases were found';
  String restoreFailed(Object error) => isJapanese
      ? '購入を復元できませんでした: $error'
      : 'Could not restore purchases: $error';
  String get purchaseFailed => isJapanese ? '購入に失敗しました' : 'Purchase failed';
  String get proActivated =>
      isJapanese ? '給油帳 Proが有効になりました' : 'Fuel Log Pro is now active';
  String get backupExported =>
      isJapanese ? 'バックアップを書き出しました' : 'Backup exported';
  String backupFailed(Object error) =>
      isJapanese ? 'バックアップに失敗しました: $error' : 'Backup failed: $error';
  String get importBackupMessage => isJapanese
      ? '現在の車両・給油記録・レシート画像を、選択したバックアップの内容で置き換えます。'
      : 'The selected backup will replace current vehicles, fuel records, and receipt images.';
  String get chooseRestoreFile =>
      isJapanese ? '復元ファイルを選ぶ' : 'Choose restore file';
  String get invalidBackupFormat =>
      isJapanese ? 'バックアップ形式が正しくありません' : 'Invalid backup format';
  String get unsupportedBackupVersion => isJapanese
      ? 'このバージョンでは読み込めないバックアップです'
      : 'This backup cannot be imported by this version';
  String get backupMissingVehicles => isJapanese
      ? '車両データが含まれていません'
      : 'The backup does not contain vehicle data';
  String get backupRestored => isJapanese ? 'バックアップを復元しました' : 'Backup restored';
  String restoreBackupFailed(Object error) =>
      isJapanese ? '復元に失敗しました: $error' : 'Restore failed: $error';
  String get loadSampleDataMessage => isJapanese
      ? '現在の車両・給油記録を、レンジローバー・296・LMのサンプルデータに置き換えます。'
      : 'Replace current vehicles and fuel records with Range Rover, 296, and LM sample data.';
  String get loadAction => isJapanese ? '読み込む' : 'Load';
  String get sampleDataLoaded =>
      isJapanese ? 'サンプルデータを読み込みました' : 'Sample data loaded';
  String get resetAllDataMessage => isJapanese
      ? '車両、給油記録、Pro状態を初期化します。画像ファイル自体は端末内に残ります。'
      : 'Vehicles, fuel records, and Pro status will be reset. Image files remain on device.';
  String get resetAction => isJapanese ? '初期化する' : 'Reset';
  String get resetDone => isJapanese ? '初期化しました' : 'Reset complete';
  String get csvSaved => isJapanese ? 'CSVを保存しました' : 'CSV saved';
  String get pdfSaved => isJapanese ? 'PDFを保存しました' : 'PDF saved';
  String get pdfSaveFailed =>
      isJapanese ? 'PDFの保存に失敗しました' : 'Could not save PDF';
  String get pdfPathUnavailable =>
      isJapanese ? 'PDFの保存先を取得できませんでした' : 'Could not get a PDF save path';
  String get documentsPathUnavailable => isJapanese
      ? 'Documentsディレクトリを取得できませんでした'
      : 'Could not get the Documents directory';
  String get expenseGuideMessage => isJapanese
      ? '給油を記録するときに、個人・経費・按分を選択できます。ホームと集計の区分別で、期間ごとの総額を確認し、数字をタップするとその給油を表示します。按分は事業利用割合を指定し、経費対象額を集計とCSVに出します。'
      : 'When adding fuel, choose personal, business, or split. Home and Stats show each category total for the period, and tapping a number lists those fills. Split uses a business-use percentage and includes the deductible amount in Stats and CSV.';
  String get iCloudGuideMessage => isJapanese
      ? '純正のiCloud設定に給油帳を表示するには、Apple DeveloperのBundle IDとXcode署名でiCloud Capabilityを有効にする必要があります。'
      : 'To show Fuel Log in native iCloud settings, enable the iCloud capability for the Bundle ID in Apple Developer and Xcode signing.';
  List<String> get iCloudGuideFeatures => isJapanese
      ? const [
          '自社サーバーには送信しません',
          'XcodeのSigning & CapabilitiesでiCloudを有効化します',
          'Apple DeveloperのBundle ID側でもiCloudをONにします',
          '署名設定が完了したビルドでiPhoneのiCloud設定に表示されます',
          '端末内データは引き続きローカル保存を基本にします',
        ]
      : const [
          'Data is not sent to a company server',
          'Enable iCloud in Xcode Signing & Capabilities',
          'Enable iCloud on the Bundle ID in Apple Developer',
          'It appears in iPhone iCloud settings after signing is configured',
          'Local storage remains the default data model',
        ];
  String get privacyMessage => isJapanese
      ? '給油帳はログインを使わず、自社サーバーへデータを送信しません。車両、給油記録、レシート画像、バックアップは端末内に保存されます。'
      : 'Fuel Log does not use login or send data to a company server. Vehicles, fuel records, receipt images, and backups are stored on device.';
  List<String> get privacyFeatures => isJapanese
      ? const [
          'カメラ/写真は車両画像とレシート添付にのみ使用します',
          'CSV、PDF、バックアップはユーザー操作で共有します',
          '購入状態はApp Storeの購入/復元結果で管理します',
        ]
      : const [
          'Camera and photos are used only for vehicle images and receipt attachments',
          'CSV, PDF, and backups are shared only by user action',
          'Purchase status is managed by App Store purchase and restore results',
        ];
  String get deleteRecord => isJapanese ? 'この記録を削除' : 'Delete this record';
  String get deleteRecordTitle => isJapanese ? '給油記録を削除' : 'Delete fuel record';
  String get deleteRecordMessage => isJapanese
      ? 'この操作は取り消せません。レシート写真の参照もこの記録から外れます。'
      : 'This cannot be undone. The receipt photo reference will be removed from this record.';
  String get businessUsePercent => isJapanese ? '事業利用割合' : 'Business use';
  String get deductibleHint => isJapanese
      ? '金額を入力すると経費対象額を表示します'
      : 'Enter an amount to show the deductible amount';
  String deductibleValue(int amount) => isJapanese
      ? '経費対象額 ${_formatYen(amount)}'
      : 'Deductible ${_formatYen(amount)}';
  String get annualSummary => isJapanese ? '年間サマリー' : 'Annual summary';
  String get vehicleCount => isJapanese ? '車両数' : 'Vehicles';
  String get annualFuelReport => isJapanese ? '年間給油レポート' : 'Annual Fuel Report';
  String get generated => isJapanese ? '作成日時' : 'Generated';
  String get noDataAvailable => isJapanese ? 'データがありません' : 'No data available';
  String inputRequired(String label) =>
      isJapanese ? '$labelを入力してください' : 'Enter $label';
  String get invalidNumber =>
      isJapanese ? '正しい数値を入力してください' : 'Enter a valid number';
  String get byCategory => isJapanese ? '区分別' : 'By category';
  String get categoryShort => isJapanese ? '区分' : 'Category';
  String get thisMonthCategory => isJapanese ? '今月の区分' : 'This month';
  String get thisYearCategory => isJapanese ? '今年の区分' : 'This year';
  String get allPeriods => isJapanese ? 'すべて' : 'All';
  String get allTime => isJapanese ? '全期間' : 'All time';
  String get noCategoryRecords =>
      isJapanese ? 'この区分の記録はありません' : 'No records in this category';
  String get deductibleShort => isJapanese ? '対象' : 'Deductible';
  String get editFromDetail =>
      isJapanese ? 'タップして区分を修正' : 'Tap to edit the category';
  String periodLabel(SpendPeriod period, DateTime now) {
    return switch (period) {
      SpendPeriod.month =>
        isJapanese ? '${now.year}年${now.month}月' : '${now.year}/${now.month}',
      SpendPeriod.year => isJapanese ? '${now.year}年' : '${now.year}',
      SpendPeriod.all => allTime,
    };
  }
}

_AppStrings get _strings => _AppStrings(_activeLocale.languageCode == 'ja');

enum AppThemePreference {
  system,
  dark,
  light;

  String get label {
    return switch (this) {
      AppThemePreference.system => _strings.systemSetting,
      AppThemePreference.dark => _strings.dark,
      AppThemePreference.light => _strings.light,
    };
  }

  String get subtitle {
    return switch (this) {
      AppThemePreference.system => _strings.themeSystemSubtitle,
      AppThemePreference.dark => _strings.themeDarkSubtitle,
      AppThemePreference.light => _strings.themeLightSubtitle,
    };
  }

  ThemeMode get themeMode {
    return switch (this) {
      AppThemePreference.system => ThemeMode.system,
      AppThemePreference.dark => ThemeMode.dark,
      AppThemePreference.light => ThemeMode.light,
    };
  }

  Brightness effectiveBrightness(Brightness platformBrightness) {
    return switch (this) {
      AppThemePreference.system => platformBrightness,
      AppThemePreference.dark => Brightness.dark,
      AppThemePreference.light => Brightness.light,
    };
  }

  static AppThemePreference fromStoredValue(String? value) {
    return AppThemePreference.values.firstWhere(
      (preference) => preference.name == value,
      orElse: () => AppThemePreference.dark,
    );
  }
}

enum ExpenseCategory {
  personal,
  business,
  split;

  String get label {
    return switch (this) {
      ExpenseCategory.personal => _strings.personal,
      ExpenseCategory.business => _strings.business,
      ExpenseCategory.split => _strings.split,
    };
  }

  String get csvValue {
    return switch (this) {
      ExpenseCategory.personal => 'personal',
      ExpenseCategory.business => 'business',
      ExpenseCategory.split => 'split',
    };
  }

  static ExpenseCategory fromJson(Object? value) {
    return ExpenseCategory.values.firstWhere(
      (category) => category.name == value || category.csvValue == value,
      orElse: () => ExpenseCategory.personal,
    );
  }
}

String _intlLocaleName([Locale? locale]) {
  final value = locale ?? _activeLocale;
  final country = value.countryCode;
  if (country == null || country.isEmpty) {
    return value.languageCode;
  }
  return '${value.languageCode}_$country';
}

String _formatDecimal(
  num value, {
  int fractionDigits = 1,
  bool useGrouping = true,
}) {
  final formatter = NumberFormat.decimalPattern(_intlLocaleName())
    ..minimumFractionDigits = fractionDigits
    ..maximumFractionDigits = fractionDigits;
  if (!useGrouping) {
    formatter.turnOffGrouping();
  }
  return formatter.format(value);
}

String _formatInputNumber(num value, {int fractionDigits = 1}) {
  return value.toStringAsFixed(fractionDigits);
}

double? _parseUserNumber(String text) {
  final normalized = text.trim().replaceAll(',', '').replaceAll(' ', '');
  return double.tryParse(normalized);
}

String _formatYen(int amount) {
  return NumberFormat.currency(
    locale: _intlLocaleName(),
    symbol: '¥',
    decimalDigits: 0,
  ).format(amount);
}

String _formatDateShort(DateTime date) {
  return DateFormat.Md(_intlLocaleName()).format(date);
}

String _formatDateFull(DateTime date) {
  return DateFormat.yMd(_intlLocaleName()).format(date);
}

String _formatMonthLabel(int month) {
  if (_strings.isJapanese) {
    return '$month月';
  }
  return DateFormat.MMM(_intlLocaleName()).format(DateTime(2000, month));
}

double _displayDistance(num kilometers) {
  return _activeMeasurementSystem == _MeasurementSystem.us
      ? kilometers * 0.6213711922
      : kilometers.toDouble();
}

double _displayVolume(double liters) {
  return _activeMeasurementSystem == _MeasurementSystem.us
      ? liters * 0.2641720524
      : liters;
}

double _displayEfficiency(double kilometersPerLiter) {
  return _activeMeasurementSystem == _MeasurementSystem.us
      ? kilometersPerLiter * 2.352145833
      : kilometersPerLiter;
}

int _inputDistanceToKm(String text) {
  final value = _parseUserNumber(text) ?? 0;
  return _activeMeasurementSystem == _MeasurementSystem.us
      ? (value / 0.6213711922).round()
      : value.round();
}

double _inputVolumeToLiters(String text) {
  final value = _parseUserNumber(text) ?? 0;
  return _activeMeasurementSystem == _MeasurementSystem.us
      ? value / 0.2641720524
      : value;
}

String get _distanceUnit =>
    _activeMeasurementSystem == _MeasurementSystem.us ? 'mi' : 'km';

String get _volumeUnit =>
    _activeMeasurementSystem == _MeasurementSystem.us ? 'gal' : 'L';

String get _efficiencyUnit =>
    _activeMeasurementSystem == _MeasurementSystem.us ? 'mpg' : 'km/L';

String _formatDistance(num kilometers, {int fractionDigits = 0}) {
  return '${_formatDecimal(_displayDistance(kilometers), fractionDigits: fractionDigits)} $_distanceUnit';
}

String _formatVolume(double liters, {int fractionDigits = 1}) {
  return '${_formatDecimal(_displayVolume(liters), fractionDigits: fractionDigits)} $_volumeUnit';
}

String _formatEfficiency(double kilometersPerLiter, {int fractionDigits = 1}) {
  return '${_formatDecimal(_displayEfficiency(kilometersPerLiter), fractionDigits: fractionDigits)} $_efficiencyUnit';
}

String _formatEfficiencyValue(double kilometersPerLiter) {
  return _formatDecimal(
    _displayEfficiency(kilometersPerLiter),
    fractionDigits: 1,
  );
}

Future<String?> _pickCropAndSaveImage({
  required BuildContext context,
  required String directoryName,
  required String prefix,
}) async {
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    showDragHandle: true,
    backgroundColor: _luxuryBlack,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          _screenPadding,
          _space4,
          _screenPadding,
          _space20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _strings.selectPhoto,
              style: TextStyle(
                color: _ink,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: _space12),
            _PickerOption(
              label: _strings.takePhoto,
              selected: false,
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            _PickerOption(
              label: _strings.choosePhoto,
              selected: false,
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    ),
  );
  if (source == null) {
    return null;
  }

  final picked = await ImagePicker().pickImage(
    source: source,
    imageQuality: 90,
    maxWidth: 2400,
  );
  if (picked == null) {
    return null;
  }

  final cropped = await ImageCropper().cropImage(
    sourcePath: picked.path,
    aspectRatio: const CropAspectRatio(ratioX: 3, ratioY: 2),
    compressQuality: 90,
    uiSettings: [
      AndroidUiSettings(
        toolbarTitle: _strings.adjustPhoto,
        lockAspectRatio: true,
      ),
      IOSUiSettings(
        title: _strings.adjustPhoto,
        doneButtonTitle: _strings.done,
        cancelButtonTitle: _strings.cancel,
        aspectRatioLockEnabled: true,
        resetAspectRatioEnabled: false,
        aspectRatioPickerButtonHidden: true,
      ),
    ],
  );
  if (cropped == null) {
    return null;
  }

  final documents = await _appDocumentsDirectory();
  final imageDir = Directory(p.join(documents.path, directoryName));
  await imageDir.create(recursive: true);
  final fileName = '${prefix}_${DateTime.now().millisecondsSinceEpoch}.jpg';
  final savedPath = p.join(imageDir.path, fileName);
  await File(cropped.path).copy(savedPath);
  return p.join(directoryName, fileName);
}

Future<Directory> _appDocumentsDirectory() async {
  final path = await PdfReportService.documentsDirectoryPath();
  _documentsDirectoryPath = path;
  return Directory(path);
}

String? _resolveStoredFilePath(String? storedPath) {
  if (storedPath == null || storedPath.isEmpty) {
    return null;
  }
  if (p.isAbsolute(storedPath)) {
    return storedPath;
  }
  final documentsPath = _documentsDirectoryPath;
  if (documentsPath == null) {
    return null;
  }
  return p.join(documentsPath, storedPath);
}

bool _storedFileExists(String? storedPath) {
  final resolved = _resolveStoredFilePath(storedPath);
  return resolved != null && File(resolved).existsSync();
}

ImageProvider? _storedImageProvider(String? storedPath) {
  final resolved = _resolveStoredFilePath(storedPath);
  if (resolved == null || !File(resolved).existsSync()) {
    return null;
  }
  return FileImage(File(resolved));
}

String? _relativeStoredFilePath(String? storedPath) {
  if (storedPath == null || storedPath.isEmpty || !p.isAbsolute(storedPath)) {
    return storedPath;
  }
  final normalized = p.normalize(storedPath);
  final documentsPath = _documentsDirectoryPath;
  if (documentsPath != null) {
    final normalizedDocuments = p.normalize(documentsPath);
    if (p.isWithin(normalizedDocuments, normalized)) {
      return p.relative(normalized, from: normalizedDocuments);
    }
  }
  final marker = '${p.separator}Documents${p.separator}';
  final markerIndex = normalized.indexOf(marker);
  if (markerIndex >= 0) {
    return normalized.substring(markerIndex + marker.length);
  }
  return storedPath;
}

class KyuuyuChoApp extends StatefulWidget {
  const KyuuyuChoApp({super.key});

  @override
  State<KyuuyuChoApp> createState() => _KyuuyuChoAppState();
}

class _KyuuyuChoAppState extends State<KyuuyuChoApp>
    with WidgetsBindingObserver {
  AppThemePreference _themePreference = AppThemePreference.dark;
  AppLanguagePreference _languagePreference = AppLanguagePreference.system;
  AppUnitPreference _unitPreference = AppUnitPreference.system;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_loadAppPreferences());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() {
    if (_themePreference == AppThemePreference.system) {
      setState(() {});
    }
  }

  Future<void> _loadAppPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    final theme = AppThemePreference.fromStoredValue(
      prefs.getString(_themePreferenceKey),
    );
    final language = AppLanguagePreference.fromStoredValue(
      prefs.getString(_languagePreferenceKey),
    );
    final units = AppUnitPreference.fromStoredValue(
      prefs.getString(_unitPreferenceKey),
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _themePreference = theme;
      _languagePreference = language;
      _unitPreference = units;
    });
  }

  Future<void> _setThemePreference(AppThemePreference preference) async {
    if (_themePreference == preference) {
      return;
    }
    setState(() => _themePreference = preference);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themePreferenceKey, preference.name);
  }

  Future<void> _setLanguagePreference(AppLanguagePreference preference) async {
    if (_languagePreference == preference) {
      return;
    }
    setState(() => _languagePreference = preference);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_languagePreferenceKey, preference.name);
  }

  Future<void> _setUnitPreference(AppUnitPreference preference) async {
    if (_unitPreference == preference) {
      return;
    }
    setState(() => _unitPreference = preference);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_unitPreferenceKey, preference.name);
  }

  @override
  Widget build(BuildContext context) {
    final platformBrightness =
        WidgetsBinding.instance.platformDispatcher.platformBrightness;
    final platformLocale = WidgetsBinding.instance.platformDispatcher.locale;
    final effectiveLocale = _languagePreference.effectiveLocale(platformLocale);
    _activeLocale = effectiveLocale;
    _activeMeasurementSystem = _unitPreference._effectiveSystem(
      effectiveLocale,
    );
    _applyAppPalette(_themePreference.effectiveBrightness(platformBrightness));
    return MaterialApp(
      title: _strings.appTitle,
      debugShowCheckedModeBanner: false,
      locale: _languagePreference.locale,
      supportedLocales: const [Locale('ja', 'JP'), Locale('en', 'US')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      theme: _buildAppTheme(_lightPalette),
      darkTheme: _buildAppTheme(_darkPalette),
      themeMode: _themePreference.themeMode,
      builder: (context, child) {
        final brightness = Theme.of(context).brightness;
        _activeLocale = Localizations.localeOf(context);
        _activeMeasurementSystem = _unitPreference._effectiveSystem(
          _activeLocale,
        );
        _applyAppPalette(brightness);
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: brightness == Brightness.light
              ? SystemUiOverlayStyle.dark
              : SystemUiOverlayStyle.light,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: FuelHomePage(
        themePreference: _themePreference,
        languagePreference: _languagePreference,
        unitPreference: _unitPreference,
        onThemePreferenceChanged: _setThemePreference,
        onLanguagePreferenceChanged: _setLanguagePreference,
        onUnitPreferenceChanged: _setUnitPreference,
      ),
    );
  }
}

ThemeData _buildAppTheme(_AppPalette palette) {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: palette.blue,
        brightness: palette.brightness,
      ).copyWith(
        primary: palette.blue,
        onPrimary: palette.onAccent,
        surface: palette.luxuryBlack,
        onSurface: palette.ink,
        error: palette.deepRed,
      );

  return ThemeData(
    colorScheme: scheme,
    fontFamily: _bodyFont,
    fontFamilyFallback: const [
      'Hiragino Sans',
      'Hiragino Kaku Gothic ProN',
      'Hiragino Sans GB',
      'Helvetica Neue',
    ],
    scaffoldBackgroundColor: palette.luxuryBlack,
    appBarTheme: AppBarTheme(
      backgroundColor: palette.luxuryBlack,
      surfaceTintColor: palette.luxuryBlack,
      foregroundColor: palette.ink,
      iconTheme: IconThemeData(color: palette.ink),
      titleTextStyle: const TextStyle(
        fontFamily: _bodyFont,
        fontFamilyFallback: [
          'Hiragino Sans',
          'Hiragino Kaku Gothic ProN',
          'Hiragino Sans GB',
          'Helvetica Neue',
        ],
        fontSize: 20,
        fontWeight: FontWeight.w800,
      ).copyWith(color: palette.ink),
      systemOverlayStyle: palette.brightness == Brightness.light
          ? SystemUiOverlayStyle.dark
          : SystemUiOverlayStyle.light,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: palette.luxuryBlack,
      modalBackgroundColor: palette.luxuryBlack,
      dragHandleColor: palette.line,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: palette.blue,
        foregroundColor: palette.onAccent,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(foregroundColor: palette.blue),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: palette.blue,
      thumbColor: palette.blue,
      inactiveTrackColor: palette.line,
    ),
    useMaterial3: true,
  );
}

class FuelRecord {
  const FuelRecord({
    this.carId,
    required this.carName,
    required this.date,
    required this.odometerKm,
    required this.liters,
    required this.amountYen,
    required this.isFullTank,
    this.hasReceipt = false,
    this.receiptPath,
    this.memo = '',
    this.expenseCategory = ExpenseCategory.personal,
    this.businessUsePercent = 0,
  });

  final String? carId;
  final String carName;
  final DateTime date;
  final int odometerKm;
  final double liters;
  final int amountYen;
  final bool isFullTank;
  final bool hasReceipt;
  final String? receiptPath;
  final String memo;
  final ExpenseCategory expenseCategory;
  final int businessUsePercent;

  int get deductibleAmountYen {
    return (amountYen * businessUsePercent / 100).round();
  }

  String get categoryBadgeLabel {
    return switch (expenseCategory) {
      ExpenseCategory.personal => expenseCategory.label,
      ExpenseCategory.business =>
        '${expenseCategory.label} $businessUsePercent%',
      ExpenseCategory.split =>
        '${expenseCategory.label} $businessUsePercent% ・ ${_formatYen(deductibleAmountYen)}',
    };
  }

  FuelRecord copyWith({
    String? carId,
    String? carName,
    DateTime? date,
    int? odometerKm,
    double? liters,
    int? amountYen,
    bool? isFullTank,
    bool? hasReceipt,
    String? receiptPath,
    String? memo,
    ExpenseCategory? expenseCategory,
    int? businessUsePercent,
  }) {
    return FuelRecord(
      carId: carId ?? this.carId,
      carName: carName ?? this.carName,
      date: date ?? this.date,
      odometerKm: odometerKm ?? this.odometerKm,
      liters: liters ?? this.liters,
      amountYen: amountYen ?? this.amountYen,
      isFullTank: isFullTank ?? this.isFullTank,
      hasReceipt: hasReceipt ?? this.hasReceipt,
      receiptPath: receiptPath ?? this.receiptPath,
      memo: memo ?? this.memo,
      expenseCategory: expenseCategory ?? this.expenseCategory,
      businessUsePercent: businessUsePercent ?? this.businessUsePercent,
    );
  }

  double? fuelEfficiencyFrom(FuelRecord? previous) {
    if (previous == null) {
      return null;
    }
    final distance = odometerKm - previous.odometerKm;
    if (distance <= 0 || liters <= 0) {
      return null;
    }
    return distance / liters;
  }

  bool usesFullTankMethodWith(FuelRecord? previous) {
    return previous != null && isFullTank && previous.isFullTank;
  }

  Map<String, Object?> toJson() {
    return {
      'carId': carId,
      'carName': carName,
      'date': date.toIso8601String(),
      'odometerKm': odometerKm,
      'liters': liters,
      'amountYen': amountYen,
      'isFullTank': isFullTank,
      'hasReceipt': hasReceipt,
      'receiptPath': receiptPath,
      'memo': memo,
      'expenseCategory': expenseCategory.name,
      'businessUsePercent': businessUsePercent,
    };
  }

  static FuelRecord fromJson(Map<String, Object?> json) {
    final expenseCategory = ExpenseCategory.fromJson(json['expenseCategory']);
    final percent =
        (json['businessUsePercent'] as num?)?.toInt() ??
        switch (expenseCategory) {
          ExpenseCategory.personal => 0,
          ExpenseCategory.business => 100,
          ExpenseCategory.split => 50,
        };
    return FuelRecord(
      carId: json['carId'] as String?,
      carName: json['carName'] as String? ?? '',
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
      odometerKm: (json['odometerKm'] as num?)?.toInt() ?? 0,
      liters: (json['liters'] as num?)?.toDouble() ?? 0,
      amountYen: (json['amountYen'] as num?)?.toInt() ?? 0,
      isFullTank: json['isFullTank'] as bool? ?? true,
      hasReceipt: json['hasReceipt'] as bool? ?? false,
      receiptPath: json['receiptPath'] as String?,
      memo: json['memo'] as String? ?? '',
      expenseCategory: expenseCategory,
      businessUsePercent: percent.clamp(0, 100).toInt(),
    );
  }
}

enum SpendPeriod { month, year, all }

bool recordInSpendPeriod(FuelRecord record, SpendPeriod period, DateTime now) {
  return switch (period) {
    SpendPeriod.month =>
      record.date.year == now.year && record.date.month == now.month,
    SpendPeriod.year => record.date.year == now.year,
    SpendPeriod.all => true,
  };
}

class CategorySpend {
  const CategorySpend({required this.category, required this.records});

  final ExpenseCategory category;
  final List<FuelRecord> records;

  int get grossYen => records.fold(0, (sum, record) => sum + record.amountYen);

  int get deductibleYen =>
      records.fold(0, (sum, record) => sum + record.deductibleAmountYen);

  int get count => records.length;
}

List<CategorySpend> categorySpendOf(Iterable<FuelRecord> records) {
  final source = records.toList();
  return [
    for (final category in ExpenseCategory.values)
      CategorySpend(
        category: category,
        records:
            source
                .where((record) => record.expenseCategory == category)
                .toList()
              ..sort((a, b) => b.date.compareTo(a.date)),
      ),
  ];
}

Color categoryAccent(ExpenseCategory category) {
  return switch (category) {
    ExpenseCategory.personal => _muted,
    ExpenseCategory.business => _blue,
    ExpenseCategory.split => _goldAccent,
  };
}

class MonthCategoryTotals {
  const MonthCategoryTotals({
    required this.year,
    required this.month,
    required this.personalYen,
    required this.businessYen,
    required this.splitYen,
    this.maintenanceYen = 0,
    this.maintenanceByKind = const {},
  });

  final int year;
  final int month;
  final int personalYen;
  final int businessYen;
  final int splitYen;
  final int maintenanceYen;
  final Map<MaintenanceKind, int> maintenanceByKind;

  int get fuelYen => personalYen + businessYen + splitYen;

  int get totalYen => fuelYen + maintenanceYen;

  int yenFor(ExpenseCategory category) {
    return switch (category) {
      ExpenseCategory.personal => personalYen,
      ExpenseCategory.business => businessYen,
      ExpenseCategory.split => splitYen,
    };
  }
}

List<MonthCategoryTotals> monthCategoryTotalsOf(
  Iterable<FuelRecord> records,
  SpendPeriod period,
  DateTime now, {
  Iterable<MaintenanceCost> maintenance = const [],
}) {
  final source = records
      .where((record) => recordInSpendPeriod(record, period, now))
      .toList();
  final costs = maintenance.toList();
  MonthCategoryTotals bucket(int year, int month) {
    var personal = 0;
    var business = 0;
    var split = 0;
    for (final record in source) {
      if (record.date.year != year || record.date.month != month) {
        continue;
      }
      switch (record.expenseCategory) {
        case ExpenseCategory.personal:
          personal += record.amountYen;
        case ExpenseCategory.business:
          business += record.amountYen;
        case ExpenseCategory.split:
          split += record.amountYen;
      }
    }
    final byKind = <MaintenanceKind, int>{};
    var maintenanceYen = 0;
    final monthStart = DateTime(year, month, 1);
    final monthEnd = DateTime(year, month + 1, 1);
    for (final cost in costs) {
      if (period == SpendPeriod.all &&
          cost.endDate == null &&
          !monthStart.isBefore(DateTime(now.year + 1, 1, 1))) {
        continue;
      }
      final occurrences = maintenanceOccurrenceCount(
        cost,
        monthStart,
        monthEnd,
      );
      if (occurrences == 0) {
        continue;
      }
      final amount = cost.amountYen * occurrences;
      byKind[cost.kind] = (byKind[cost.kind] ?? 0) + amount;
      maintenanceYen += amount;
    }
    return MonthCategoryTotals(
      year: year,
      month: month,
      personalYen: personal,
      businessYen: business,
      splitYen: split,
      maintenanceYen: maintenanceYen,
      maintenanceByKind: byKind,
    );
  }

  return switch (period) {
    SpendPeriod.month => [bucket(now.year, now.month)],
    SpendPeriod.year => [
      for (var month = 1; month <= 12; month += 1) bucket(now.year, month),
    ],
    SpendPeriod.all => () {
      final keys = <(int, int)>{
        for (final record in source) (record.date.year, record.date.month),
      };
      for (final cost in costs) {
        var cursor = DateTime(cost.startDate.year, cost.startDate.month, 1);
        final limit = maintenanceOccurrencesInPeriod(
          cost,
          SpendPeriod.all,
          now,
        );
        if (limit == 0) {
          continue;
        }
        for (var index = 0; index < 600; index += 1) {
          final monthEnd = DateTime(cursor.year, cursor.month + 1, 1);
          if (maintenanceOccurrenceCount(cost, cursor, monthEnd) > 0) {
            keys.add((cursor.year, cursor.month));
          }
          cursor = monthEnd;
          if (!cursor.isBefore(maintenancePeriodEnd(SpendPeriod.all, now)) &&
              (cost.endDate == null ||
                  !cursor.isBefore(
                    DateTime(cost.endDate!.year, cost.endDate!.month + 1, 1),
                  ))) {
            break;
          }
        }
      }
      final ordered = keys.toList()
        ..sort((a, b) {
          final byYear = a.$1.compareTo(b.$1);
          return byYear != 0 ? byYear : a.$2.compareTo(b.$2);
        });
      return [
        for (final key in ordered)
          if (bucket(key.$1, key.$2).totalYen > 0) bucket(key.$1, key.$2),
      ];
    }(),
  };
}

enum MaintenanceKind {
  tax,
  insurance,
  parking,
  loan,
  inspection,
  toll,
  other;

  String get label {
    return switch (this) {
      MaintenanceKind.tax => _strings.taxCost,
      MaintenanceKind.insurance => _strings.insurance,
      MaintenanceKind.parking => _strings.parking,
      MaintenanceKind.loan => _strings.loan,
      MaintenanceKind.inspection => _strings.inspection,
      MaintenanceKind.toll => _strings.toll,
      MaintenanceKind.other => _strings.otherCost,
    };
  }

  static MaintenanceKind fromJson(Object? value) {
    return MaintenanceKind.values.firstWhere(
      (kind) => kind.name == value,
      orElse: () => MaintenanceKind.other,
    );
  }
}

enum CostRecurrence {
  once,
  monthly,
  yearly;

  String get label {
    return switch (this) {
      CostRecurrence.once => _strings.once,
      CostRecurrence.monthly => _strings.everyMonth,
      CostRecurrence.yearly => _strings.everyYear,
    };
  }

  static CostRecurrence fromJson(Object? value) {
    return CostRecurrence.values.firstWhere(
      (recurrence) => recurrence.name == value,
      orElse: () => CostRecurrence.once,
    );
  }
}

class MaintenanceCost {
  const MaintenanceCost({
    required this.id,
    required this.carId,
    required this.kind,
    required this.amountYen,
    required this.startDate,
    this.recurrence = CostRecurrence.once,
    this.endDate,
    this.memo = '',
    this.expenseCategory = ExpenseCategory.personal,
    this.businessUsePercent = 0,
  });

  final String id;
  final String carId;
  final MaintenanceKind kind;
  final int amountYen;
  final DateTime startDate;
  final CostRecurrence recurrence;
  final DateTime? endDate;
  final String memo;
  final ExpenseCategory expenseCategory;
  final int businessUsePercent;

  int deductibleFor(int occurrences) {
    return (amountYen * occurrences * businessUsePercent / 100).round();
  }

  Map<String, Object?> toJson() {
    return {
      'id': id,
      'carId': carId,
      'kind': kind.name,
      'amountYen': amountYen,
      'startDate': startDate.toIso8601String(),
      'recurrence': recurrence.name,
      'endDate': endDate?.toIso8601String(),
      'memo': memo,
      'expenseCategory': expenseCategory.name,
      'businessUsePercent': businessUsePercent,
    };
  }

  static MaintenanceCost fromJson(Map<String, Object?> json) {
    final expenseCategory = ExpenseCategory.fromJson(json['expenseCategory']);
    final percent =
        (json['businessUsePercent'] as num?)?.toInt() ??
        switch (expenseCategory) {
          ExpenseCategory.personal => 0,
          ExpenseCategory.business => 100,
          ExpenseCategory.split => 50,
        };
    return MaintenanceCost(
      id: json['id'] as String? ?? _createLocalId('cost'),
      carId: json['carId'] as String? ?? '',
      kind: MaintenanceKind.fromJson(json['kind']),
      amountYen: (json['amountYen'] as num?)?.toInt() ?? 0,
      startDate:
          DateTime.tryParse(json['startDate'] as String? ?? '') ??
          DateTime.now(),
      recurrence: CostRecurrence.fromJson(json['recurrence']),
      endDate: DateTime.tryParse(json['endDate'] as String? ?? ''),
      memo: json['memo'] as String? ?? '',
      expenseCategory: expenseCategory,
      businessUsePercent: percent.clamp(0, 100).toInt(),
    );
  }
}

List<MaintenanceCost> maintenanceCostsFromJsonList(Object? value) {
  if (value is! List) {
    return const [];
  }
  return value
      .whereType<Map>()
      .map((item) => MaintenanceCost.fromJson(Map<String, Object?>.from(item)))
      .where((cost) => cost.carId.isNotEmpty)
      .toList();
}

DateTime maintenancePeriodStart(SpendPeriod period, DateTime now) {
  return switch (period) {
    SpendPeriod.month => DateTime(now.year, now.month, 1),
    SpendPeriod.year => DateTime(now.year, 1, 1),
    SpendPeriod.all => DateTime(1970, 1, 1),
  };
}

DateTime maintenancePeriodEnd(SpendPeriod period, DateTime now) {
  return switch (period) {
    SpendPeriod.month => DateTime(now.year, now.month + 1, 1),
    SpendPeriod.year => DateTime(now.year + 1, 1, 1),
    SpendPeriod.all => DateTime(now.year + 1, 1, 1),
  };
}

int _daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

DateTime _occurrenceOn(DateTime anchor, int year, int month) {
  final day = anchor.day > _daysInMonth(year, month)
      ? _daysInMonth(year, month)
      : anchor.day;
  return DateTime(year, month, day);
}

int maintenanceOccurrenceCount(
  MaintenanceCost cost,
  DateTime periodStart,
  DateTime periodEndExclusive,
) {
  final anchor = DateTime(
    cost.startDate.year,
    cost.startDate.month,
    cost.startDate.day,
  );
  final start = DateTime(periodStart.year, periodStart.month, periodStart.day);
  var end = DateTime(
    periodEndExclusive.year,
    periodEndExclusive.month,
    periodEndExclusive.day,
  );
  if (!end.isAfter(start)) {
    return 0;
  }
  final itemEnd = cost.endDate;
  if (itemEnd != null) {
    final itemExclusive = DateTime(
      itemEnd.year,
      itemEnd.month,
      itemEnd.day,
    ).add(const Duration(days: 1));
    if (!itemExclusive.isAfter(start)) {
      return 0;
    }
    if (itemExclusive.isBefore(end)) {
      end = itemExclusive;
    }
  }
  var count = 0;
  switch (cost.recurrence) {
    case CostRecurrence.once:
      if (!anchor.isBefore(start) && anchor.isBefore(end)) {
        count = 1;
      }
    case CostRecurrence.monthly:
      var year = anchor.year;
      var month = anchor.month;
      for (var index = 0; index < 600; index += 1) {
        final occurrence = _occurrenceOn(anchor, year, month);
        if (!occurrence.isBefore(end)) {
          break;
        }
        if (!occurrence.isBefore(anchor) && !occurrence.isBefore(start)) {
          count += 1;
        }
        month += 1;
        if (month > 12) {
          month = 1;
          year += 1;
        }
      }
    case CostRecurrence.yearly:
      for (var year = anchor.year; year < anchor.year + 600; year += 1) {
        final occurrence = _occurrenceOn(anchor, year, anchor.month);
        if (!occurrence.isBefore(end)) {
          break;
        }
        if (!occurrence.isBefore(anchor) && !occurrence.isBefore(start)) {
          count += 1;
        }
      }
  }
  return count;
}

int maintenanceOccurrencesInPeriod(
  MaintenanceCost cost,
  SpendPeriod period,
  DateTime now,
) {
  final start = maintenancePeriodStart(period, now);
  var end = maintenancePeriodEnd(period, now);
  if (period == SpendPeriod.all && cost.endDate != null) {
    final itemExclusive = DateTime(
      cost.endDate!.year,
      cost.endDate!.month,
      cost.endDate!.day,
    ).add(const Duration(days: 1));
    if (itemExclusive.isAfter(end)) {
      end = itemExclusive;
    }
  }
  return maintenanceOccurrenceCount(cost, start, end);
}

String _csvDay(DateTime date) {
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '${date.year}-$month-$day';
}

List<List<dynamic>> maintenanceCsvRows(
  Iterable<MaintenanceCost> costs,
  DateTime now,
) {
  return [
    [
      'maintenance',
      'id',
      'car_id',
      'kind',
      'recurrence',
      'start_date',
      'amount_yen',
      'occurrences_this_year',
      'year_amount_yen',
      'expense_category',
      'business_use_percent',
      'memo',
      'end_date',
    ],
    for (final cost in costs)
      [
        'maintenance',
        cost.id,
        cost.carId,
        cost.kind.name,
        cost.recurrence.name,
        _csvDay(cost.startDate),
        cost.amountYen,
        maintenanceOccurrencesInPeriod(cost, SpendPeriod.year, now),
        cost.amountYen *
            maintenanceOccurrencesInPeriod(cost, SpendPeriod.year, now),
        cost.expenseCategory.csvValue,
        cost.businessUsePercent,
        cost.memo,
        cost.endDate == null ? '' : _csvDay(cost.endDate!),
      ],
  ];
}

int maintenanceAmountInPeriod(
  MaintenanceCost cost,
  SpendPeriod period,
  DateTime now,
) {
  return cost.amountYen * maintenanceOccurrencesInPeriod(cost, period, now);
}

int maintenanceTotalInPeriod(
  Iterable<MaintenanceCost> costs,
  SpendPeriod period,
  DateTime now, {
  String? carId,
}) {
  return costs
      .where((cost) => carId == null || cost.carId == carId)
      .fold<int>(
        0,
        (sum, cost) => sum + maintenanceAmountInPeriod(cost, period, now),
      );
}

class PdfReportService {
  static const _channel = MethodChannel('jp.ayato.kyuuyuCho/pdf_report');

  static Future<String> saveAnnualReport(Map<String, Object?> payload) async {
    final path = await _channel.invokeMethod<String>(
      'saveAnnualReport',
      payload,
    );
    if (path == null || path.isEmpty) {
      throw PlatformException(
        code: 'empty_path',
        message: _strings.pdfPathUnavailable,
      );
    }
    return path;
  }

  static Future<void> shareFile(String path) async {
    await _channel.invokeMethod<void>('shareFile', {'path': path});
  }

  static Future<String?> pickBackupFile() async {
    return _channel.invokeMethod<String>('pickBackupFile');
  }

  static Future<String> documentsDirectoryPath() async {
    final path = await _channel.invokeMethod<String>('documentsDirectoryPath');
    if (path == null || path.isEmpty) {
      throw PlatformException(
        code: 'empty_documents_path',
        message: _strings.documentsPathUnavailable,
      );
    }
    return path;
  }
}

Future<void> _presentFileActionSheet({
  required BuildContext context,
  required String path,
  required String fallbackMessage,
}) async {
  try {
    await PdfReportService.shareFile(path);
  } on PlatformException catch (error) {
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(error.message ?? fallbackMessage)));
  }
}

class CarProfile {
  const CarProfile({
    required this.id,
    required this.name,
    this.model = '',
    this.photoPath,
  });

  final String id;
  final String name;
  final String model;
  final String? photoPath;

  String get displayName => model.isEmpty ? name : '$name / $model';

  bool hasSameIdentityAs(CarProfile other) {
    return name.trim() == other.name.trim() &&
        model.trim() == other.model.trim();
  }

  bool matchesRecord(FuelRecord record) {
    return record.carId == id ||
        (record.carId == null &&
            (record.carName == name || record.carName == displayName));
  }

  CarProfile copyWith({
    String? id,
    String? name,
    String? model,
    String? photoPath,
  }) {
    return CarProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      model: model ?? this.model,
      photoPath: photoPath ?? this.photoPath,
    );
  }

  Map<String, Object?> toJson() {
    return {'id': id, 'name': name, 'model': model, 'photoPath': photoPath};
  }

  static CarProfile fromJson(Map<String, Object?> json) {
    return CarProfile(
      id: json['id'] as String? ?? _createLocalId('car'),
      name: json['name'] as String? ?? '',
      model: json['model'] as String? ?? '',
      photoPath: json['photoPath'] as String?,
    );
  }
}

String _createLocalId(String prefix) {
  return '${prefix}_${DateTime.now().microsecondsSinceEpoch}';
}

class _TopVehicleView {
  const _TopVehicleView({
    required this.key,
    required this.name,
    required this.model,
    required this.photoPath,
    required this.records,
  });

  final String key;
  final String name;
  final String model;
  final String? photoPath;
  final List<FuelRecord> records;
}

class _TopVehiclePage {
  const _TopVehiclePage({
    required this.vehicle,
    required this.latest,
    required this.lifetimeEfficiency,
    required this.latestOdometerKm,
    required this.lifetimeLiters,
    required this.efficiencyTrend,
  });

  final _TopVehicleView vehicle;
  final FuelRecord? latest;
  final double? lifetimeEfficiency;
  final int? latestOdometerKm;
  final double lifetimeLiters;
  final _EfficiencyTrend? efficiencyTrend;
}

class _EfficiencyTrend {
  const _EfficiencyTrend({required this.latest, required this.previous});

  final double latest;
  final double previous;

  double get delta => latest - previous;

  double get ratio {
    if (previous <= 0) {
      return 0.5;
    }
    return (latest / previous).clamp(0.65, 1.35);
  }

  double get progress => ((ratio - 0.65) / 0.70).clamp(0.0, 1.0);

  String get label {
    final prefix = _strings.vsPrevious;
    if (delta.abs() < 0.05) {
      return '$prefix ±0.0 $_efficiencyUnit';
    }
    final sign = delta > 0 ? '+' : '';
    return '$prefix $sign${_formatEfficiencyValue(delta)} $_efficiencyUnit';
  }

  Color get color {
    if (delta > 0.05) {
      return _blue;
    }
    if (delta < -0.05) {
      return _deepSlate;
    }
    return _muted;
  }
}

class _EfficiencyPoint {
  const _EfficiencyPoint({
    required this.record,
    required this.previous,
    required this.value,
    required this.isFullTankMethod,
  });

  final FuelRecord record;
  final FuelRecord previous;
  final double value;
  final bool isFullTankMethod;
}

List<_EfficiencyPoint> _efficiencyPoints(List<FuelRecord> records) {
  final sorted = List<FuelRecord>.of(records)
    ..sort((a, b) {
      final odometerOrder = a.odometerKm.compareTo(b.odometerKm);
      if (odometerOrder != 0) {
        return odometerOrder;
      }
      return a.date.compareTo(b.date);
    });
  final points = <_EfficiencyPoint>[];
  for (var index = 1; index < sorted.length; index += 1) {
    final record = sorted[index];
    final previous = sorted[index - 1];
    final value = record.fuelEfficiencyFrom(previous);
    if (value == null) {
      continue;
    }
    points.add(
      _EfficiencyPoint(
        record: record,
        previous: previous,
        value: value,
        isFullTankMethod: record.usesFullTankMethodWith(previous),
      ),
    );
  }
  return points;
}

double? _averageEfficiency(List<FuelRecord> records) {
  final points = _efficiencyPoints(records);
  if (points.isEmpty) {
    return null;
  }
  return points.fold<double>(0, (sum, point) => sum + point.value) /
      points.length;
}

_EfficiencyTrend? _efficiencyTrendFromRecords(List<FuelRecord> records) {
  final points = _efficiencyPoints(records);
  if (points.length < 2) {
    return null;
  }
  return _EfficiencyTrend(
    latest: points.last.value,
    previous: points[points.length - 2].value,
  );
}

const _sampleCars = <CarProfile>[
  CarProfile(
    id: 'sample_range_rover',
    name: 'レンジローバー',
    model: 'Land Rover Range Rover',
  ),
  CarProfile(id: 'sample_lexus_lm', name: 'LM', model: 'Lexus LM'),
  CarProfile(id: 'sample_ferrari_296', name: '296', model: 'Ferrari 296'),
];

CarProfile _migrateSampleCar(CarProfile car) {
  final migratedName = _migrateSampleCarName(car.name);
  if (migratedName == car.name) {
    return car;
  }
  return _sampleCars.firstWhere((sample) => sample.name == migratedName);
}

String _migrateSampleCarName(String name) {
  return switch (name) {
    'ハイエース' => 'レンジローバー',
    'ロードスター' => 'LM',
    'ジムニー' => '296',
    'マカンGTS' => '296',
    _ => name,
  };
}

List<FuelRecord> _sampleFuelRecords(DateTime today) {
  DateTime date(int daysAgo) {
    final value = today.subtract(Duration(days: daysAgo));
    return DateTime(value.year, value.month, value.day);
  }

  FuelRecord record({
    required CarProfile car,
    required int daysAgo,
    required int odometerKm,
    required double liters,
    required int amountYen,
    String memo = '',
    ExpenseCategory category = ExpenseCategory.personal,
    int? businessUsePercent,
  }) {
    final percent =
        businessUsePercent ??
        switch (category) {
          ExpenseCategory.personal => 0,
          ExpenseCategory.business => 100,
          ExpenseCategory.split => 50,
        };
    return FuelRecord(
      carId: car.id,
      carName: car.displayName,
      date: date(daysAgo),
      odometerKm: odometerKm,
      liters: liters,
      amountYen: amountYen,
      isFullTank: true,
      hasReceipt: false,
      memo: memo,
      expenseCategory: category,
      businessUsePercent: percent,
    );
  }

  final rangeRover = _sampleCars[0];
  final lm = _sampleCars[1];
  final ferrari296 = _sampleCars[2];

  return [
    record(
      car: rangeRover,
      daysAgo: 20,
      odometerKm: 22640,
      liters: 38.4,
      amountYen: 6912,
      memo: 'サンプル',
      category: ExpenseCategory.personal,
    ),
    record(
      car: rangeRover,
      daysAgo: 11,
      odometerKm: 23000,
      liters: 32.1,
      amountYen: 5778,
      category: ExpenseCategory.split,
      businessUsePercent: 40,
    ),
    record(
      car: rangeRover,
      daysAgo: 2,
      odometerKm: 23360,
      liters: 32.2,
      amountYen: 5796,
      category: ExpenseCategory.business,
    ),
    record(
      car: ferrari296,
      daysAgo: 19,
      odometerKm: 4180,
      liters: 47.6,
      amountYen: 9044,
    ),
    record(
      car: ferrari296,
      daysAgo: 10,
      odometerKm: 4454,
      liters: 48.0,
      amountYen: 9120,
    ),
    record(
      car: ferrari296,
      daysAgo: 1,
      odometerKm: 4740,
      liters: 50.2,
      amountYen: 9538,
    ),
    record(
      car: lm,
      daysAgo: 18,
      odometerKm: 12880,
      liters: 48.0,
      amountYen: 8640,
      category: ExpenseCategory.business,
    ),
    record(
      car: lm,
      daysAgo: 9,
      odometerKm: 13190,
      liters: 44.8,
      amountYen: 8064,
      category: ExpenseCategory.split,
      businessUsePercent: 60,
    ),
    record(
      car: lm,
      daysAgo: 3,
      odometerKm: 13501,
      liters: 45.2,
      amountYen: 8136,
      category: ExpenseCategory.personal,
    ),
  ]..sort((a, b) => b.date.compareTo(a.date));
}

List<MaintenanceCost> _sampleMaintenanceCosts(DateTime today) {
  final yearStart = DateTime(today.year, 1, 1);
  final monthStart = DateTime(today.year, today.month, 1);
  return [
    MaintenanceCost(
      id: 'sample_range_insurance',
      carId: 'sample_range_rover',
      kind: MaintenanceKind.insurance,
      amountYen: 10000,
      startDate: yearStart,
      recurrence: CostRecurrence.monthly,
      memo: 'サンプル',
    ),
    MaintenanceCost(
      id: 'sample_range_inspection',
      carId: 'sample_range_rover',
      kind: MaintenanceKind.inspection,
      amountYen: 50000,
      startDate: monthStart,
      recurrence: CostRecurrence.once,
    ),
    MaintenanceCost(
      id: 'sample_lm_parking',
      carId: 'sample_lexus_lm',
      kind: MaintenanceKind.parking,
      amountYen: 20000,
      startDate: yearStart,
      recurrence: CostRecurrence.monthly,
    ),
  ];
}

class FuelHomePage extends StatefulWidget {
  const FuelHomePage({
    super.key,
    required this.themePreference,
    required this.languagePreference,
    required this.unitPreference,
    required this.onThemePreferenceChanged,
    required this.onLanguagePreferenceChanged,
    required this.onUnitPreferenceChanged,
  });

  final AppThemePreference themePreference;
  final AppLanguagePreference languagePreference;
  final AppUnitPreference unitPreference;
  final ValueChanged<AppThemePreference> onThemePreferenceChanged;
  final ValueChanged<AppLanguagePreference> onLanguagePreferenceChanged;
  final ValueChanged<AppUnitPreference> onUnitPreferenceChanged;

  @override
  State<FuelHomePage> createState() => _FuelHomePageState();
}

class _FuelHomePageState extends State<FuelHomePage> {
  final List<FuelRecord> _records = <FuelRecord>[];
  final List<MaintenanceCost> _maintenance = <MaintenanceCost>[];
  final PageController _topPageController = PageController();

  final List<CarProfile> _cars = List<CarProfile>.of(_sampleCars);
  bool _isLoading = true;
  bool _setupComplete = true;
  bool _proUnlocked = false;
  bool _showRecordHint = false;
  bool _recordHintShownThisSession = false;
  String? _selectedCarId;
  DateTime? _lastRecordHintAt;
  Timer? _recordHintTimer;
  int _topAnimationDirection = 1;
  SpendPeriod _categoryPeriod = SpendPeriod.year;

  @override
  void initState() {
    super.initState();
    _loadStoredData();
  }

  @override
  void dispose() {
    _recordHintTimer?.cancel();
    _topPageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        body: SafeArea(
          child: Center(child: CircularProgressIndicator(color: _blue)),
        ),
      );
    }

    if (!_setupComplete) {
      return InitialSetupPage(onComplete: _completeInitialSetup);
    }

    final today = DateTime.now();
    final topVehiclePages = _topVehiclePages();
    final topView = _selectedTopVehicle();
    final selectedTopIndex = topVehiclePages.indexWhere(
      (page) => page.vehicle.key == topView.key,
    );
    _syncTopPage(selectedTopIndex < 0 ? 0 : selectedTopIndex);
    final selectedRecords = List<FuelRecord>.of(topView.records)
      ..sort((a, b) => b.date.compareTo(a.date));
    final visibleRecords = selectedRecords;
    final monthlyRecords = visibleRecords
        .where(
          (record) => recordInSpendPeriod(record, SpendPeriod.month, today),
        )
        .toList();
    final yearlyRecords = visibleRecords
        .where((record) => recordInSpendPeriod(record, SpendPeriod.year, today))
        .toList();
    final monthlyTotal =
        monthlyRecords.fold<int>(
          0,
          (total, record) => total + record.amountYen,
        ) +
        maintenanceTotalInPeriod(
          _maintenance,
          SpendPeriod.month,
          today,
          carId: topView.key,
        );
    final yearlyTotal =
        yearlyRecords.fold<int>(
          0,
          (total, record) => total + record.amountYen,
        ) +
        maintenanceTotalInPeriod(
          _maintenance,
          SpendPeriod.year,
          today,
          carId: topView.key,
        );
    final categoryRecords = _categoryPeriod == SpendPeriod.month
        ? monthlyRecords
        : yearlyRecords;
    final categorySpend = categorySpendOf(categoryRecords);
    final historyTitle = _categoryPeriod == SpendPeriod.month
        ? _strings.historyThisMonth
        : _strings.historyThisYear;
    final historyPeriodLabel = _strings.periodLabel(_categoryPeriod, today);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _HomeTopBar(
              onSummaryTap: _showSummaryPage,
              onSettingsTap: _showSettingsPage,
            ),
            Expanded(
              child: _records.isEmpty
                  ? const _EmptyHome()
                  : CustomScrollView(
                      slivers: [
                        SliverToBoxAdapter(
                          child: _VehicleHeader(
                            pages: topVehiclePages,
                            controller: _topPageController,
                            selectedIndex: selectedTopIndex < 0
                                ? 0
                                : selectedTopIndex,
                            onPageChanged: _changeTopVehiclePage,
                            onCarTap: _pickTopCar,
                            onEditCar: _editCarById,
                            onEfficiencyTap: _showEfficiencyPage,
                          ),
                        ),
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(
                            _screenPadding,
                            18,
                            _screenPadding,
                            0,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: _StatusGrid(
                              monthlyTotal: monthlyTotal,
                              yearlyTotal: yearlyTotal,
                              receiptCount: visibleRecords
                                  .where((r) => r.hasReceipt)
                                  .length,
                              onMonthTap: () => _openCostItems(
                                title: _strings.thisMonth,
                                period: SpendPeriod.month,
                                carId: topView.key,
                                vehicleName: topView.name,
                              ),
                              onYearTap: () => _openCostItems(
                                title: _strings.thisYear,
                                period: SpendPeriod.year,
                                carId: topView.key,
                                vehicleName: topView.name,
                              ),
                              onReceiptTap: () =>
                                  _openReceipts(carId: topView.key),
                            ),
                          ),
                        ),
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(
                            _screenPadding,
                            8,
                            _screenPadding,
                            0,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: Text(
                              _strings.fuelPlusMaintenance,
                              style: TextStyle(color: _muted, fontSize: 12),
                            ),
                          ),
                        ),
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(
                            _screenPadding,
                            _tileGap,
                            _screenPadding,
                            0,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: _CategoryTotalStrip(
                              period: _categoryPeriod,
                              spends: categorySpend,
                              onPeriodChanged: (period) {
                                setState(() => _categoryPeriod = period);
                              },
                              onOpen: (spend) => _openCategoryDetail(
                                spend: spend,
                                periodLabel: _strings.periodLabel(
                                  _categoryPeriod,
                                  today,
                                ),
                                vehicleName: topView.name,
                              ),
                            ),
                          ),
                        ),
                        SliverPadding(
                          padding: const EdgeInsets.fromLTRB(
                            _screenPadding,
                            _sectionGap,
                            _screenPadding,
                            0,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: _MaintenancePanel(
                              costs: _maintenance
                                  .where((cost) => cost.carId == topView.key)
                                  .toList(),
                              period: _categoryPeriod,
                              now: today,
                              onAdd: () => _editMaintenance(carId: topView.key),
                              onOpenKind: (kind) => _openMaintenanceKind(
                                kind: kind,
                                carId: topView.key,
                                vehicleName: topView.name,
                                period: _categoryPeriod,
                              ),
                            ),
                          ),
                        ),
                        SliverPadding(
                          padding: EdgeInsets.fromLTRB(
                            _screenPadding,
                            _sectionGap,
                            _screenPadding,
                            _tileGap,
                          ),
                          sliver: SliverToBoxAdapter(
                            child: Text(
                              historyTitle,
                              style: TextStyle(
                                color: _ink,
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        if (categoryRecords.isEmpty)
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(
                              _screenPadding,
                              0,
                              _screenPadding,
                              28,
                            ),
                            sliver: SliverToBoxAdapter(
                              child: Text(
                                _strings.noRecordsInPeriod(historyPeriodLabel),
                                style: TextStyle(
                                  color: _muted,
                                  fontSize: 14,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          )
                        else
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(
                              _screenPadding,
                              0,
                              _screenPadding,
                              28,
                            ),
                            sliver: SliverList.separated(
                              itemCount: categoryRecords.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: _tileGap),
                              itemBuilder: (context, index) {
                                final record = categoryRecords[index];
                                final fullIndex = selectedRecords.indexOf(
                                  record,
                                );
                                final previous =
                                    fullIndex >= 0 &&
                                        fullIndex + 1 < selectedRecords.length
                                    ? selectedRecords[fullIndex + 1]
                                    : null;
                                final recordIndex = _records.indexOf(record);
                                final efficiency = record.fuelEfficiencyFrom(
                                  previous,
                                );
                                final isReferenceEfficiency =
                                    efficiency != null &&
                                    !record.usesFullTankMethodWith(previous);
                                return _StaggeredSlideFade(
                                  key: ValueKey(
                                    'record-${topView.key}-$index-${record.date.millisecondsSinceEpoch}',
                                  ),
                                  index: index,
                                  direction: _topAnimationDirection,
                                  child: _FuelRecordTile(
                                    record: record,
                                    efficiency: efficiency,
                                    isReferenceEfficiency:
                                        isReferenceEfficiency,
                                    onTap: () =>
                                        _showEditRecordSheet(recordIndex),
                                  ),
                                );
                              },
                            ),
                          ),
                      ],
                    ),
            ),
            _HomeRecordDock(
              showHint: _showRecordHint,
              onHintTap: _hideRecordHint,
              onRecordTap: () => _showAddRecordSheet(context),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAddRecordSheet(BuildContext context) async {
    _hideRecordHint();
    final topView = _selectedTopVehicle();
    final initialCarId = topView.key;
    final result = await showModalBottomSheet<Object>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: _luxuryBlack,
      builder: (context) => _AddRecordSheet(
        cars: _cars,
        proUnlocked: _proUnlocked,
        initialCarId: initialCarId,
      ),
    );
    if (result is! FuelRecord) {
      return;
    }
    setState(() {
      _records.insert(0, result);
      _records.sort((a, b) => b.date.compareTo(a.date));
    });
    await _saveStoredData();
  }

  Future<Object?> _editStoredRecord(FuelRecord record) {
    final index = _records.indexOf(record);
    if (index < 0) {
      return Future<Object?>.value();
    }
    return _showEditRecordSheet(index);
  }

  Future<Object?> _showEditRecordSheet(int index) async {
    final result = await showModalBottomSheet<Object>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: _luxuryBlack,
      builder: (context) => _AddRecordSheet(
        cars: _cars,
        proUnlocked: _proUnlocked,
        initialRecord: _records[index],
        allowDelete: true,
      ),
    );
    if (result == null) {
      return null;
    }
    setState(() {
      if (result is FuelRecord) {
        _records[index] = result;
        _records.sort((a, b) => b.date.compareTo(a.date));
      } else if (result is _DeleteRecordAction) {
        _records.removeAt(index);
      }
    });
    await _saveStoredData();
    return result;
  }

  Future<void> _openCostItems({
    required String title,
    required SpendPeriod period,
    String? carId,
    String? vehicleName,
    bool fuelOnly = false,
    bool receiptsOnly = false,
  }) {
    final now = DateTime.now();
    final fuel = _records.where((record) {
      final carMatches = carId == null || record.carId == carId;
      final inPeriod = recordInSpendPeriod(record, period, now);
      final receiptMatches = !receiptsOnly || record.hasReceipt;
      return carMatches && inPeriod && receiptMatches;
    }).toList()..sort((a, b) => b.date.compareTo(a.date));
    final costs = fuelOnly || receiptsOnly
        ? const <MaintenanceCost>[]
        : _maintenance.where((cost) {
            final carMatches = carId == null || cost.carId == carId;
            return carMatches &&
                maintenanceOccurrencesInPeriod(cost, period, now) > 0;
          }).toList();
    return Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => _CostItemsPage(
          title: title,
          subtitle: vehicleName == null
              ? _strings.periodLabel(period, now)
              : '$vehicleName · ${_strings.periodLabel(period, now)}',
          fuel: fuel,
          costs: costs,
          period: period,
          now: now,
          carName: (id) {
            final matches = _cars.where((car) => car.id == id);
            return matches.isEmpty ? id : matches.first.name;
          },
          onEditFuel: _editStoredRecord,
          onEditCost: (existing) => _editMaintenance(existing: existing),
        ),
      ),
    );
  }

  Future<void> _openReceipts({String? carId}) {
    final records = _records
        .where(
          (record) =>
              record.hasReceipt && (carId == null || record.carId == carId),
        )
        .toList();
    return Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) =>
            ReceiptListPage(records: records, onEdit: _editStoredRecord),
      ),
    );
  }

  Future<void> _editCarById(String carId) async {
    final matches = _cars.where((item) => item.id == carId);
    if (matches.isEmpty) {
      return;
    }
    final current = matches.first;
    final result = await showModalBottomSheet<Object>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: _luxuryBlack,
      builder: (context) => _CarEditorSheet(
        title: _strings.editVehicle,
        actionLabel: _strings.saveAction,
        initialCar: current,
        existingCars: _cars,
      ),
    );
    if (result is! CarProfile) {
      return;
    }
    setState(() {
      final index = _cars.indexWhere((item) => item.id == result.id);
      if (index >= 0) {
        _cars[index] = result;
      }
      for (
        var recordIndex = 0;
        recordIndex < _records.length;
        recordIndex += 1
      ) {
        if (_records[recordIndex].carId == result.id) {
          _records[recordIndex] = _records[recordIndex].copyWith(
            carName: result.displayName,
          );
        }
      }
    });
    await _saveStoredData();
  }

  Future<Object?> _editMaintenance({
    MaintenanceCost? existing,
    String? carId,
    MaintenanceKind? kind,
  }) async {
    final result = await showModalBottomSheet<Object>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: _luxuryBlack,
      builder: (context) => _MaintenanceEditorSheet(
        cars: _cars,
        proUnlocked: _proUnlocked,
        existing: existing,
        initialCarId: existing?.carId ?? carId ?? _selectedCarId,
        initialKind: existing?.kind ?? kind ?? MaintenanceKind.insurance,
      ),
    );
    if (result == null) {
      return null;
    }
    setState(() {
      if (result is MaintenanceCost) {
        final index = _maintenance.indexWhere((cost) => cost.id == result.id);
        if (index >= 0) {
          _maintenance[index] = result;
        } else {
          _maintenance.add(result);
        }
      } else if (result is _DeleteMaintenanceAction) {
        _maintenance.removeWhere((cost) => cost.id == result.id);
      }
    });
    await _saveStoredData();
    return result;
  }

  Future<void> _openMaintenanceKind({
    required MaintenanceKind kind,
    required SpendPeriod period,
    String? carId,
    String? vehicleName,
  }) {
    final now = DateTime.now();
    return Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => _MaintenanceDetailPage(
          kind: kind,
          period: period,
          now: now,
          vehicleName: vehicleName,
          costs: _maintenance
              .where(
                (cost) =>
                    cost.kind == kind && (carId == null || cost.carId == carId),
              )
              .toList(),
          carName: (id) {
            final matches = _cars.where((car) => car.id == id);
            return matches.isEmpty ? id : matches.first.name;
          },
          onEdit: (existing) =>
              _editMaintenance(existing: existing, carId: carId, kind: kind),
          onAdd: () => _editMaintenance(carId: carId, kind: kind),
        ),
      ),
    );
  }

  Future<void> _openCategoryDetail({
    required CategorySpend spend,
    required String periodLabel,
    String? vehicleName,
  }) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => _CategoryDetailPage(
          category: spend.category,
          periodLabel: periodLabel,
          vehicleName: vehicleName,
          records: spend.records,
          onEditRecord: _editStoredRecord,
        ),
      ),
    );
  }

  Future<void> _pickTopCar() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      backgroundColor: _luxuryBlack,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            _screenPadding,
            _space4,
            _screenPadding,
            _space20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _strings.topVehicle,
                style: TextStyle(
                  color: _ink,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: _space12),
              for (final car in _cars)
                _PickerOption(
                  label: car.displayName,
                  selected: car.id == _selectedCarId,
                  onTap: () => Navigator.pop(context, car.id),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked == null) {
      return;
    }
    final keys = _topVehicleKeys();
    final nextIndex = keys.indexOf(picked);
    await _animateTopPageTo(nextIndex < 0 ? 0 : nextIndex);
  }

  Future<void> _animateTopPageTo(int index) async {
    final keys = _topVehicleKeys();
    if (index < 0 || index >= keys.length) {
      return;
    }
    final currentIndex = keys.indexOf(_selectedCarId ?? _cars.first.id);
    final safeCurrentIndex = currentIndex < 0 ? 0 : currentIndex;
    setState(() {
      _topAnimationDirection = index >= safeCurrentIndex ? 1 : -1;
      _selectedCarId = keys[index];
    });
    if (_topPageController.hasClients) {
      await _topPageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 460),
        curve: Curves.easeInOutCubicEmphasized,
      );
    }
    await _saveStoredData();
  }

  Future<void> _changeTopVehiclePage(int index) async {
    final keys = _topVehicleKeys();
    if (index < 0 || index >= keys.length) {
      return;
    }
    final currentIndex = keys.indexOf(_selectedCarId ?? _cars.first.id);
    if (keys[index] == _selectedCarId) {
      return;
    }
    setState(() {
      _topAnimationDirection = index >= currentIndex ? 1 : -1;
      _selectedCarId = keys[index];
    });
    await _saveStoredData();
  }

  void _syncTopPage(int index) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_topPageController.hasClients) {
        return;
      }
      final currentPage = _topPageController.page?.round();
      if (currentPage != index) {
        _topPageController.jumpToPage(index);
      }
    });
  }

  List<String> _topVehicleKeys() {
    return <String>[..._cars.map((car) => car.id)];
  }

  Future<void> _showSummaryPage() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => SummaryPage(
          records: _records,
          cars: _cars,
          maintenance: _maintenance,
          onEditRecord: _editStoredRecord,
          onEditMaintenance: _editMaintenance,
        ),
      ),
    );
    _scheduleRecordHint(force: true, delay: const Duration(milliseconds: 280));
  }

  Future<void> _showEfficiencyPage(_TopVehicleView vehicle) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => FuelEfficiencyPage(
          vehicleName: vehicle.name,
          vehicleModel: vehicle.model,
          records: vehicle.records,
          onEditRecord: _editStoredRecord,
        ),
      ),
    );
  }

  Future<void> _showSettingsPage() async {
    final result = await Navigator.of(context).push<_SettingsResult>(
      MaterialPageRoute(
        builder: (context) => SettingsPage(
          cars: List<CarProfile>.of(_cars),
          records: List<FuelRecord>.of(_records),
          maintenance: List<MaintenanceCost>.of(_maintenance),
          proUnlocked: _proUnlocked,
          themePreference: widget.themePreference,
          languagePreference: widget.languagePreference,
          unitPreference: widget.unitPreference,
          onThemePreferenceChanged: widget.onThemePreferenceChanged,
          onLanguagePreferenceChanged: widget.onLanguagePreferenceChanged,
          onUnitPreferenceChanged: widget.onUnitPreferenceChanged,
        ),
      ),
    );
    if (result == null) {
      return;
    }
    if (result.themePreference != widget.themePreference) {
      widget.onThemePreferenceChanged(result.themePreference);
    }
    if (result.languagePreference != widget.languagePreference) {
      widget.onLanguagePreferenceChanged(result.languagePreference);
    }
    if (result.unitPreference != widget.unitPreference) {
      widget.onUnitPreferenceChanged(result.unitPreference);
    }
    setState(() {
      final carsById = {for (final car in result.cars) car.id: car};
      for (var index = 0; index < _records.length; index += 1) {
        final car = carsById[_records[index].carId];
        if (car != null && _records[index].carName != car.displayName) {
          _records[index] = _records[index].copyWith(carName: car.displayName);
        }
      }
      _cars
        ..clear()
        ..addAll(result.cars);
      _records
        ..clear()
        ..addAll(result.records);
      _maintenance
        ..clear()
        ..addAll(result.maintenance);
      if (!_cars.any((car) => car.id == _selectedCarId)) {
        _selectedCarId = _cars.first.id;
      }
      _proUnlocked = result.proUnlocked;
    });
    await _saveStoredData();
    _scheduleRecordHint(force: true, delay: const Duration(milliseconds: 280));
  }

  Future<void> _loadStoredData() async {
    await _appDocumentsDirectory();
    final prefs = await SharedPreferences.getInstance();
    final recordsJson = prefs.getString(_recordsKey);
    final carsJson = prefs.getString(_carsKey);
    final maintenanceJson = prefs.getString(_maintenanceKey);
    _selectedCarId = prefs.getString(_selectedCarKey);
    var migratedStoredSamples = false;
    var migratedMediaPaths = false;
    _proUnlocked = prefs.getBool(_proUnlockedKey) ?? false;
    _setupComplete =
        prefs.getBool(_setupCompleteKey) ??
        (recordsJson != null || carsJson != null);

    if (recordsJson != null) {
      final decoded = jsonDecode(recordsJson) as List<dynamic>;
      _records
        ..clear()
        ..addAll(
          decoded
              .whereType<Map>()
              .map((item) {
                var record = FuelRecord.fromJson(
                  Map<String, Object?>.from(item),
                );
                final migratedName = _migrateSampleCarName(record.carName);
                if (migratedName != record.carName) {
                  migratedStoredSamples = true;
                  record = record.copyWith(carName: migratedName);
                }
                final relativeReceiptPath = _relativeStoredFilePath(
                  record.receiptPath,
                );
                if (relativeReceiptPath != record.receiptPath) {
                  migratedMediaPaths = true;
                  record = record.copyWith(receiptPath: relativeReceiptPath);
                }
                return record;
              })
              .where((record) => record.carName.isNotEmpty),
        )
        ..sort((a, b) => b.date.compareTo(a.date));
    }

    _maintenance
      ..clear()
      ..addAll(
        maintenanceCostsFromJsonList(
          maintenanceJson == null ? null : jsonDecode(maintenanceJson),
        ),
      );

    if (carsJson != null) {
      final decoded = jsonDecode(carsJson) as List<dynamic>;
      final cars = decoded
          .map((item) {
            if (item is String) {
              return CarProfile(id: _createLocalId('car'), name: item);
            }
            if (item is Map) {
              return CarProfile.fromJson(Map<String, Object?>.from(item));
            }
            return null;
          })
          .nonNulls
          .map((car) {
            final migrated = _migrateSampleCar(car);
            if (migrated.name != car.name) {
              migratedStoredSamples = true;
            }
            final relativePhotoPath = _relativeStoredFilePath(
              migrated.photoPath,
            );
            if (relativePhotoPath != migrated.photoPath) {
              migratedMediaPaths = true;
              return migrated.copyWith(photoPath: relativePhotoPath);
            }
            return migrated;
          })
          .where((car) => car.name.isNotEmpty);
      _cars
        ..clear()
        ..addAll(cars);
      if (_cars.isEmpty) {
        _cars.add(
          CarProfile(
            id: _createLocalId('car'),
            name: _strings.defaultVehicleName,
          ),
        );
      }
    }
    var migratedRecordIds = false;
    for (var index = 0; index < _records.length; index += 1) {
      final record = _records[index];
      if (record.carId != null && _cars.any((car) => car.id == record.carId)) {
        continue;
      }
      final car = _cars.firstWhere(
        (car) =>
            car.name == record.carName || car.displayName == record.carName,
        orElse: () => _cars.first,
      );
      _records[index] = record.copyWith(
        carId: car.id,
        carName: car.displayName,
      );
      migratedRecordIds = true;
    }
    if (_selectedCarId != null &&
        !_cars.any((car) => car.id == _selectedCarId)) {
      final selectedByLegacyName = _cars.where(
        (car) => car.name == _selectedCarId,
      );
      if (selectedByLegacyName.isNotEmpty) {
        _selectedCarId = selectedByLegacyName.first.id;
        migratedStoredSamples = true;
      }
    }
    if (_selectedCarId == null ||
        !_cars.any((car) => car.id == _selectedCarId)) {
      _selectedCarId = _records.isNotEmpty
          ? _records.first.carId ?? _cars.first.id
          : _cars.first.id;
      migratedStoredSamples = true;
    }

    if (!mounted) {
      return;
    }
    setState(() => _isLoading = false);
    _scheduleRecordHint(delay: const Duration(milliseconds: 700));
    if (migratedStoredSamples || migratedRecordIds || migratedMediaPaths) {
      await _saveStoredData();
    }
  }

  void _scheduleRecordHint({
    bool force = false,
    Duration delay = const Duration(milliseconds: 650),
  }) {
    if (!mounted || _isLoading || !_setupComplete) {
      return;
    }
    if (!force && _recordHintShownThisSession) {
      return;
    }
    final now = DateTime.now();
    if (force &&
        _lastRecordHintAt != null &&
        now.difference(_lastRecordHintAt!) < const Duration(seconds: 12)) {
      return;
    }
    _recordHintTimer?.cancel();
    _recordHintTimer = Timer(delay, () {
      if (!mounted || _isLoading || !_setupComplete) {
        return;
      }
      setState(() {
        _showRecordHint = true;
        _recordHintShownThisSession = true;
        _lastRecordHintAt = DateTime.now();
      });
      _recordHintTimer?.cancel();
      _recordHintTimer = Timer(
        const Duration(milliseconds: 3200),
        _hideRecordHint,
      );
    });
  }

  void _hideRecordHint() {
    _recordHintTimer?.cancel();
    if (!mounted || !_showRecordHint) {
      return;
    }
    setState(() => _showRecordHint = false);
  }

  Future<void> _saveStoredData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _recordsKey,
      jsonEncode(_records.map((record) => record.toJson()).toList()),
    );
    await prefs.setString(
      _carsKey,
      jsonEncode(_cars.map((car) => car.toJson()).toList()),
    );
    await prefs.setString(
      _maintenanceKey,
      jsonEncode(_maintenance.map((cost) => cost.toJson()).toList()),
    );
    await prefs.setString(_selectedCarKey, _selectedCarId ?? _cars.first.id);
    await prefs.setBool(_setupCompleteKey, _setupComplete);
    await prefs.setBool(_proUnlockedKey, _proUnlocked);
  }

  _TopVehicleView _selectedTopVehicle() {
    final car = _cars.firstWhere(
      (car) => car.id == _selectedCarId,
      orElse: () => _cars.first,
    );
    return _TopVehicleView(
      key: car.id,
      name: car.name,
      model: car.model,
      photoPath: car.photoPath,
      records: _records.where(car.matchesRecord).toList(),
    );
  }

  List<_TopVehiclePage> _topVehiclePages() {
    return _topVehicleKeys().map((key) {
      final vehicle = _vehicleViewForKey(key);
      final records = List<FuelRecord>.of(vehicle.records)
        ..sort((a, b) => b.date.compareTo(a.date));
      return _TopVehiclePage(
        vehicle: vehicle,
        latest: records.firstOrNull,
        lifetimeEfficiency: _lifetimeEfficiency(records),
        latestOdometerKm: _latestOdometerKm(records),
        lifetimeLiters: records.fold<double>(
          0,
          (sum, record) => sum + record.liters,
        ),
        efficiencyTrend: _efficiencyTrend(records),
      );
    }).toList();
  }

  _TopVehicleView _vehicleViewForKey(String key) {
    final car = _cars.firstWhere(
      (car) => car.id == key,
      orElse: () => _cars.first,
    );
    return _TopVehicleView(
      key: car.id,
      name: car.name,
      model: car.model,
      photoPath: car.photoPath,
      records: _records.where(car.matchesRecord).toList(),
    );
  }

  double? _lifetimeEfficiency(List<FuelRecord> records) {
    return _averageEfficiency(records);
  }

  _EfficiencyTrend? _efficiencyTrend(List<FuelRecord> records) {
    return _efficiencyTrendFromRecords(records);
  }

  int? _latestOdometerKm(List<FuelRecord> records) {
    if (records.isEmpty) {
      return null;
    }
    final sorted = List<FuelRecord>.of(records)
      ..sort((a, b) => b.date.compareTo(a.date));
    return sorted.first.odometerKm;
  }

  Future<void> _completeInitialSetup(List<CarProfile> cars) async {
    setState(() {
      _cars
        ..clear()
        ..addAll(cars);
      _selectedCarId = _cars.first.id;
      _setupComplete = true;
    });
    await _saveStoredData();
    _scheduleRecordHint(force: true, delay: const Duration(milliseconds: 450));
  }
}

class _HomeTopBar extends StatelessWidget {
  const _HomeTopBar({required this.onSummaryTap, required this.onSettingsTap});

  final VoidCallback onSummaryTap;
  final VoidCallback onSettingsTap;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(color: _luxuryBlack),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          _screenPadding,
          _space12,
          _screenPadding,
          _space12,
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                'KYUYUCHO',
                style: TextStyle(
                  color: _ink,
                  fontFamily: _displayFont,
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  height: 1,
                ),
              ),
            ),
            _CircleIconButton(
              icon: Icons.insert_chart_outlined,
              onTap: onSummaryTap,
            ),
            const SizedBox(width: _tileGap),
            _CircleIconButton(
              icon: Icons.settings_outlined,
              onTap: onSettingsTap,
            ),
          ],
        ),
      ),
    );
  }
}

class _VehicleHeader extends StatelessWidget {
  const _VehicleHeader({
    required this.pages,
    required this.controller,
    required this.selectedIndex,
    required this.onPageChanged,
    required this.onCarTap,
    required this.onEditCar,
    required this.onEfficiencyTap,
  });

  final List<_TopVehiclePage> pages;
  final PageController controller;
  final int selectedIndex;
  final ValueChanged<int> onPageChanged;
  final VoidCallback onCarTap;
  final ValueChanged<String> onEditCar;
  final ValueChanged<_TopVehicleView> onEfficiencyTap;

  @override
  Widget build(BuildContext context) {
    final hasPhotos = pages.any(
      (page) => _storedFileExists(page.vehicle.photoPath),
    );
    final panelHeight = hasPhotos ? 574.0 : 276.0;

    return Container(
      padding: const EdgeInsets.fromLTRB(0, 0, 0, _headerIndicatorGap),
      decoration: BoxDecoration(color: _luxuryBlack),
      child: Column(
        children: [
          SizedBox(
            height: panelHeight,
            child: PageView.builder(
              controller: controller,
              itemCount: pages.length,
              onPageChanged: onPageChanged,
              physics: const BouncingScrollPhysics(parent: PageScrollPhysics()),
              itemBuilder: (context, index) {
                final page = pages[index];
                return Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: _screenPadding,
                  ),
                  child: _VehicleHeaderPanel(
                    vehicle: page.vehicle,
                    latest: page.latest,
                    lifetimeEfficiency: page.lifetimeEfficiency,
                    latestOdometerKm: page.latestOdometerKm,
                    lifetimeLiters: page.lifetimeLiters,
                    efficiencyTrend: page.efficiencyTrend,
                    onCarTap: onCarTap,
                    onEditCar: () => onEditCar(page.vehicle.key),
                    onEfficiencyTap: () => onEfficiencyTap(page.vehicle),
                  ),
                );
              },
            ),
          ),
          if (pages.length > 1) ...[
            const SizedBox(height: _headerIndicatorGap),
            _VehiclePageIndicator(
              count: pages.length,
              selectedIndex: selectedIndex,
            ),
          ],
        ],
      ),
    );
  }
}

class _VehicleHeaderPanel extends StatelessWidget {
  const _VehicleHeaderPanel({
    required this.vehicle,
    required this.latest,
    required this.lifetimeEfficiency,
    required this.latestOdometerKm,
    required this.lifetimeLiters,
    required this.efficiencyTrend,
    required this.onCarTap,
    required this.onEditCar,
    required this.onEfficiencyTap,
  });

  final _TopVehicleView vehicle;
  final FuelRecord? latest;
  final double? lifetimeEfficiency;
  final int? latestOdometerKm;
  final double lifetimeLiters;
  final _EfficiencyTrend? efficiencyTrend;
  final VoidCallback onCarTap;
  final VoidCallback onEditCar;
  final VoidCallback onEfficiencyTap;

  @override
  Widget build(BuildContext context) {
    final vehicleImage = _storedImageProvider(vehicle.photoPath);
    final efficiencyPoints = _efficiencyPoints(vehicle.records);
    final hasReferenceEfficiency = efficiencyPoints.any(
      (point) => !point.isFullTankMethod,
    );
    return Column(
      key: ValueKey(vehicle.key),
      children: [
        const SizedBox(height: _vehicleHeaderTopGap),
        if (vehicleImage != null) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(_radiusSm),
            child: AspectRatio(
              aspectRatio: 3 / 2,
              child: Image(image: vehicleImage, fit: BoxFit.cover),
            ),
          ),
          const SizedBox(height: 18),
        ],
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            InkWell(
              onTap: onCarTap,
              borderRadius: BorderRadius.circular(_radiusSm),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: _tileGap,
                  vertical: _space8,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      vehicle.name,
                      style: TextStyle(
                        color: _ink,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: _space4),
                    Icon(Icons.keyboard_arrow_down, color: _muted, size: 20),
                  ],
                ),
              ),
            ),
            IconButton(
              onPressed: onEditCar,
              icon: Icon(Icons.edit_outlined, color: _muted, size: 18),
              tooltip: _strings.editVehicle,
            ),
          ],
        ),
        if (vehicle.model.isNotEmpty) ...[
          const SizedBox(height: _space4),
          Text(vehicle.model, style: TextStyle(color: _muted, fontSize: 13)),
        ],
        const SizedBox(height: _space4),
        Text(
          latest == null
              ? _strings.noFuelRecordsForCar
              : '${_strings.latestFuel} ${_formatDateShort(latest!.date)} ・ ${_formatDistance(latest!.odometerKm)}',
          style: TextStyle(color: _muted, fontSize: 13),
        ),
        const SizedBox(height: 18),
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onEfficiencyTap,
            borderRadius: BorderRadius.circular(_radiusSm),
            child: Container(
              padding: const EdgeInsets.fromLTRB(
                _cardPadding,
                20,
                _cardPadding,
                18,
              ),
              decoration: BoxDecoration(
                color: _panel,
                borderRadius: BorderRadius.circular(_radiusSm),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _HeroMetric(
                          label: _strings.averageEfficiency,
                          value: lifetimeEfficiency == null
                              ? '--'
                              : _formatEfficiencyValue(lifetimeEfficiency!),
                          unit: _efficiencyUnit,
                        ),
                      ),
                      Container(width: 1, height: 44, color: _line),
                      Expanded(
                        child: _HeroMetric(
                          label: 'ODO',
                          value: latestOdometerKm == null
                              ? '--'
                              : _formatDecimal(
                                  _displayDistance(latestOdometerKm!),
                                  fractionDigits: 0,
                                ),
                          unit: _distanceUnit,
                        ),
                      ),
                      Container(width: 1, height: 44, color: _line),
                      Expanded(
                        child: _HeroMetric(
                          label: _strings.totalVolume,
                          value: lifetimeLiters <= 0
                              ? '--'
                              : _formatDecimal(
                                  _displayVolume(lifetimeLiters),
                                  fractionDigits: 1,
                                ),
                          unit: _volumeUnit,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _EfficiencyTrendBar(trend: efficiencyTrend),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(Icons.touch_app_outlined, color: _muted, size: 15),
                      const SizedBox(width: _space4),
                      Expanded(
                        child: Text(
                          efficiencyTrend?.label ??
                              _strings.showEfficiencyDetail,
                          style: TextStyle(color: _muted, fontSize: 12),
                        ),
                      ),
                      Text(
                        hasReferenceEfficiency
                            ? _strings.includesReference
                            : _strings.fullTankMethod,
                        style: TextStyle(
                          color: _ink,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _VehiclePageIndicator extends StatelessWidget {
  const _VehiclePageIndicator({
    required this.count,
    required this.selectedIndex,
  });

  final int count;
  final int selectedIndex;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var index = 0; index < count; index += 1)
          AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeInOutCubic,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            width: index == selectedIndex ? 16 : 6,
            height: 6,
            decoration: BoxDecoration(
              color: index == selectedIndex ? _ink : _deepSlate,
              borderRadius: BorderRadius.circular(_radiusPill),
            ),
          ),
      ],
    );
  }
}

class _EfficiencyTrendBar extends StatelessWidget {
  const _EfficiencyTrendBar({required this.trend});

  final _EfficiencyTrend? trend;

  @override
  Widget build(BuildContext context) {
    final progress = trend?.progress ?? 0.5;
    final color = trend?.color ?? _muted;
    return ClipRRect(
      borderRadius: BorderRadius.circular(_radiusPill),
      child: LinearProgressIndicator(
        value: progress,
        minHeight: 5,
        backgroundColor: _line,
        valueColor: AlwaysStoppedAnimation<Color>(color),
      ),
    );
  }
}

class _HeroMetric extends StatelessWidget {
  const _HeroMetric({
    required this.label,
    required this.value,
    required this.unit,
  });

  final String label;
  final String value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final valueFontSize = switch (value.length) {
      >= 7 => 19.0,
      >= 6 => 21.0,
      _ => 24.0,
    };

    return Column(
      children: [
        Text(label, style: TextStyle(color: _muted, fontSize: 12)),
        const SizedBox(height: _space4),
        SizedBox(
          height: 30,
          width: double.infinity,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.center,
            child: RichText(
              maxLines: 1,
              text: TextSpan(
                style: _appTextStyle(context, color: _ink),
                children: [
                  TextSpan(
                    text: value,
                    style: _appTextStyle(
                      context,
                      color: _ink,
                      fontSize: valueFontSize,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  TextSpan(
                    text: ' $unit',
                    style: _appTextStyle(
                      context,
                      color: _muted,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _StatusGrid extends StatelessWidget {
  const _StatusGrid({
    required this.monthlyTotal,
    required this.yearlyTotal,
    required this.receiptCount,
    this.onMonthTap,
    this.onYearTap,
    this.onReceiptTap,
  });

  final int monthlyTotal;
  final int yearlyTotal;
  final int receiptCount;
  final VoidCallback? onMonthTap;
  final VoidCallback? onYearTap;
  final VoidCallback? onReceiptTap;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final gridWidth = constraints.maxWidth > 420
            ? 420.0
            : constraints.maxWidth;
        return Align(
          alignment: Alignment.centerLeft,
          child: SizedBox(
            width: gridWidth,
            child: Row(
              children: [
                Expanded(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: _StatusPanel(
                      icon: Icons.payments_outlined,
                      label: _strings.thisMonth,
                      value: _formatYen(monthlyTotal),
                      onTap: onMonthTap,
                    ),
                  ),
                ),
                const SizedBox(width: _tileGap),
                Expanded(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: _StatusPanel(
                      icon: Icons.calendar_today_outlined,
                      label: _strings.thisYear,
                      value: _formatYen(yearlyTotal),
                      onTap: onYearTap,
                    ),
                  ),
                ),
                const SizedBox(width: _tileGap),
                Expanded(
                  child: AspectRatio(
                    aspectRatio: 1,
                    child: _StatusPanel(
                      icon: Icons.document_scanner_outlined,
                      label: _strings.receipts,
                      value: _strings.receiptCount(receiptCount),
                      onTap: onReceiptTap,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _StatusPanel extends StatelessWidget {
  const _StatusPanel({
    required this.icon,
    required this.label,
    required this.value,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _panel,
      borderRadius: BorderRadius.circular(_radiusSm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(_radiusSm),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: _panel,
            borderRadius: BorderRadius.circular(_radiusSm),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.max,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: _blue, size: 22),
              const Spacer(),
              Text(label, style: TextStyle(color: _muted, fontSize: 12)),
              const SizedBox(height: _space4),
              SizedBox(
                width: double.infinity,
                height: 24,
                child: ClipRect(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    reverseDuration: const Duration(milliseconds: 160),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    layoutBuilder: (currentChild, previousChildren) {
                      return Stack(
                        alignment: Alignment.centerLeft,
                        children: [...previousChildren, ?currentChild],
                      );
                    },
                    transitionBuilder: (child, animation) {
                      return FadeTransition(opacity: animation, child: child);
                    },
                    child: Align(
                      key: ValueKey(value),
                      alignment: Alignment.centerLeft,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          value,
                          maxLines: 1,
                          style: TextStyle(
                            color: _ink,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FuelRecordTile extends StatelessWidget {
  const _FuelRecordTile({
    required this.record,
    required this.efficiency,
    required this.isReferenceEfficiency,
    required this.onTap,
  });

  final FuelRecord record;
  final double? efficiency;
  final bool isReferenceEfficiency;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(_radiusSm),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(_radiusSm),
          border: Border.all(color: _line),
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: _panel,
                borderRadius: BorderRadius.circular(23),
              ),
              child: Icon(Icons.local_gas_station, color: _blue),
            ),
            const SizedBox(width: _tileGap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${_formatDateShort(record.date)} ${record.carName}',
                          style: TextStyle(
                            color: _ink,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      _FullTankBadge(isFullTank: record.isFullTank),
                    ],
                  ),
                  const SizedBox(height: 7),
                  Text(
                    '${_formatVolume(record.liters)} ・ ${_formatYen(record.amountYen)} ・ ${efficiency == null ? _strings.waitingCalculation : '${_formatEfficiency(efficiency!)}${isReferenceEfficiency ? ' ${_strings.reference}' : ''}'}',
                    style: TextStyle(color: _muted, fontSize: 13),
                  ),
                  const SizedBox(height: 7),
                  _ExpenseBadge(record: record),
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      Icon(
                        record.hasReceipt
                            ? Icons.check_circle
                            : Icons.circle_outlined,
                        size: 15,
                        color: record.hasReceipt ? _blue : _muted,
                      ),
                      const SizedBox(width: _space4),
                      Text(
                        record.hasReceipt
                            ? _strings.receiptSaved
                            : _strings.noReceipt,
                        style: TextStyle(color: _muted, fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: _space8),
            Icon(Icons.chevron_right, color: _muted),
          ],
        ),
      ),
    );
  }
}

class _ExpenseBadge extends StatelessWidget {
  const _ExpenseBadge({required this.record});

  final FuelRecord record;

  @override
  Widget build(BuildContext context) {
    final text = record.categoryBadgeLabel;
    final personal = record.expenseCategory == ExpenseCategory.personal;
    final color = categoryAccent(record.expenseCategory);
    final foreground = personal ? _ink : color;
    final icon = switch (record.expenseCategory) {
      ExpenseCategory.personal => Icons.person_outline,
      ExpenseCategory.business => Icons.work_outline,
      ExpenseCategory.split => Icons.pie_chart_outline,
    };
    return DecoratedBox(
      decoration: BoxDecoration(
        color: personal ? _panelSoft : color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(_radiusPill),
        border: Border.all(
          color: personal ? _muted : color.withValues(alpha: 0.7),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: _space8,
          vertical: _space4,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: foreground, size: 14),
            const SizedBox(width: _space4),
            Text(
              text,
              style: TextStyle(
                color: foreground,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ReceiptListPage extends StatefulWidget {
  const ReceiptListPage({super.key, required this.records, this.onEdit});

  final List<FuelRecord> records;
  final Future<Object?> Function(FuelRecord record)? onEdit;

  @override
  State<ReceiptListPage> createState() => _ReceiptListPageState();
}

class _ReceiptListPageState extends State<ReceiptListPage> {
  late final List<FuelRecord> _records = List.of(widget.records);

  Future<void> _edit(FuelRecord record) async {
    final onEdit = widget.onEdit;
    if (onEdit == null) {
      return;
    }
    final result = await onEdit(record);
    if (!mounted || result == null) {
      return;
    }
    setState(() {
      final index = _records.indexOf(record);
      if (index < 0) {
        return;
      }
      if (result is FuelRecord) {
        if (result.hasReceipt) {
          _records[index] = result;
        } else {
          _records.removeAt(index);
        }
      } else if (result is _DeleteRecordAction) {
        _records.removeAt(index);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final receiptRecords =
        _records.where((record) => record.hasReceipt).toList()
          ..sort((a, b) => b.date.compareTo(a.date));

    return Scaffold(
      backgroundColor: _luxuryBlack,
      appBar: AppBar(
        backgroundColor: _luxuryBlack,
        surfaceTintColor: _luxuryBlack,
        title: Text(
          _strings.receipts,
          style: TextStyle(color: _ink, fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: receiptRecords.isEmpty
            ? Center(
                child: Padding(
                  padding: EdgeInsets.all(_space28),
                  child: Text(
                    _strings.noSavedReceipts,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _muted, fontSize: 16),
                  ),
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(
                  _screenPadding,
                  _tileGap,
                  _screenPadding,
                  _space28,
                ),
                itemCount: receiptRecords.length,
                separatorBuilder: (_, _) => const SizedBox(height: _tileGap),
                itemBuilder: (context, index) {
                  final record = receiptRecords[index];
                  return _ReceiptTile(
                    record: record,
                    onEdit: widget.onEdit == null ? null : () => _edit(record),
                  );
                },
              ),
      ),
    );
  }
}

class _ReceiptTile extends StatelessWidget {
  const _ReceiptTile({required this.record, this.onEdit});

  final FuelRecord record;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final receiptPath = record.receiptPath;
    final receiptImage = _storedImageProvider(receiptPath);

    return InkWell(
      onTap: () => Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (context) =>
              ReceiptDetailPage(record: record, onEdit: onEdit),
        ),
      ),
      borderRadius: BorderRadius.circular(_radiusSm),
      child: Container(
        padding: const EdgeInsets.all(_tileGap),
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(_radiusSm),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(_radiusSm),
              child: SizedBox(
                width: 64,
                height: 64,
                child: receiptImage != null
                    ? Image(image: receiptImage, fit: BoxFit.cover)
                    : Container(
                        color: _panelSoft,
                        child: Icon(Icons.receipt_long_outlined, color: _muted),
                      ),
              ),
            ),
            const SizedBox(width: _tileGap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${_formatDateFull(record.date)} ${record.carName}',
                    style: TextStyle(color: _ink, fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: _space4),
                  Text(
                    '${_formatYen(record.amountYen)} ・ ${_formatVolume(record.liters)}',
                    style: TextStyle(color: _muted, fontSize: 13),
                  ),
                  const SizedBox(height: _space4),
                  Text(
                    record.categoryBadgeLabel,
                    style: TextStyle(
                      color: record.expenseCategory == ExpenseCategory.personal
                          ? _ink
                          : categoryAccent(record.expenseCategory),
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: _muted),
          ],
        ),
      ),
    );
  }
}

class ReceiptDetailPage extends StatelessWidget {
  const ReceiptDetailPage({super.key, required this.record, this.onEdit});

  final FuelRecord record;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final receiptPath = record.receiptPath;
    final receiptImage = _storedImageProvider(receiptPath);

    return Scaffold(
      backgroundColor: _luxuryBlack,
      appBar: AppBar(
        backgroundColor: _luxuryBlack,
        surfaceTintColor: _luxuryBlack,
        title: Text(
          _strings.receipts,
          style: TextStyle(color: _ink, fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            _screenPadding,
            _tileGap,
            _screenPadding,
            _space28,
          ),
          children: [
            AspectRatio(
              aspectRatio: 3 / 4,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(_radiusSm),
                child: DecoratedBox(
                  decoration: BoxDecoration(color: _panel),
                  child: receiptImage != null
                      ? InteractiveViewer(
                          minScale: 1,
                          maxScale: 4,
                          child: Image(
                            image: receiptImage,
                            fit: BoxFit.contain,
                          ),
                        )
                      : Center(
                          child: Icon(
                            Icons.receipt_long_outlined,
                            color: _muted,
                            size: 42,
                          ),
                        ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(_cardPadding),
              decoration: BoxDecoration(
                color: _panel,
                borderRadius: BorderRadius.circular(_radiusSm),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${_formatDateFull(record.date)} ${record.carName}',
                    style: TextStyle(
                      color: _ink,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: _tileGap),
                  _ReceiptDetailRow(
                    label: _strings.amount,
                    value: _formatYen(record.amountYen),
                  ),
                  _ReceiptDetailRow(
                    label: _strings.fuelAmount,
                    value: _formatVolume(record.liters),
                  ),
                  _ReceiptDetailRow(
                    label: _strings.odometer,
                    value: _formatDistance(record.odometerKm),
                  ),
                  _ReceiptDetailRow(
                    label: _strings.expenseCategory,
                    value:
                        '${record.expenseCategory.label} ${record.businessUsePercent}%',
                  ),
                  _ReceiptDetailRow(
                    label: _strings.deductibleAmount,
                    value: _formatYen(record.deductibleAmountYen),
                  ),
                  if (record.memo.isNotEmpty)
                    _ReceiptDetailRow(label: _strings.note, value: record.memo),
                ],
              ),
            ),
            if (onEdit != null) ...[
              const SizedBox(height: 18),
              FilledButton(
                onPressed: onEdit,
                child: Text(_strings.editFuelRecord),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ReceiptDetailRow extends StatelessWidget {
  const _ReceiptDetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: _space8),
      child: Row(
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: TextStyle(
                color: _muted,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(color: _ink, fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }
}

class FuelEfficiencyPage extends StatefulWidget {
  const FuelEfficiencyPage({
    super.key,
    required this.vehicleName,
    required this.vehicleModel,
    required this.records,
    this.onEditRecord,
  });

  final String vehicleName;
  final String vehicleModel;
  final List<FuelRecord> records;
  final Future<Object?> Function(FuelRecord record)? onEditRecord;

  @override
  State<FuelEfficiencyPage> createState() => _FuelEfficiencyPageState();
}

class _FuelEfficiencyPageState extends State<FuelEfficiencyPage> {
  late final List<FuelRecord> _records = List.of(widget.records);

  Future<void> _openRecords(List<FuelRecord> records) async {
    final unique = <FuelRecord>[];
    for (final record in records) {
      if (!_records.contains(record) &&
          !unique.any((item) => identical(item, record))) {
        continue;
      }
      if (!unique.any((item) => identical(item, record))) {
        unique.add(record);
      }
    }
    if (unique.isEmpty) {
      return;
    }
    if (unique.length == 1 && widget.onEditRecord != null) {
      final result = await widget.onEditRecord!(unique.first);
      if (!mounted || result is! FuelRecord) {
        if (result is _DeleteRecordAction && mounted) {
          setState(() => _records.remove(unique.first));
        }
        return;
      }
      setState(() {
        final index = _records.indexOf(unique.first);
        if (index >= 0) {
          _records[index] = result;
        }
      });
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => _CostItemsPage(
          title: _strings.fuelEfficiency,
          subtitle: widget.vehicleName,
          fuel: unique,
          costs: const [],
          period: SpendPeriod.all,
          now: DateTime.now(),
          carName: (_) => widget.vehicleName,
          onEditFuel: widget.onEditRecord == null
              ? null
              : (record) async {
                  final result = await widget.onEditRecord!(record);
                  if (result is FuelRecord && mounted) {
                    setState(() {
                      final index = _records.indexOf(record);
                      if (index >= 0) {
                        _records[index] = result;
                      }
                    });
                  } else if (result is _DeleteRecordAction && mounted) {
                    setState(() => _records.remove(record));
                  }
                  return result;
                },
          onEditCost: null,
        ),
      ),
    );
    if (mounted) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final points = _efficiencyPoints(_records);
    final latest = points.isEmpty ? null : points.last;
    final average = _averageEfficiency(_records);
    final best = points.fold<_EfficiencyPoint?>(
      null,
      (best, point) => best == null || point.value > best.value ? point : best,
    );
    final fullTankCount = points
        .where((point) => point.isFullTankMethod)
        .length;
    final referenceCount = points.length - fullTankCount;
    final recentPoints = points.reversed.toList();

    return Scaffold(
      backgroundColor: _luxuryBlack,
      appBar: AppBar(
        backgroundColor: _luxuryBlack,
        surfaceTintColor: _luxuryBlack,
        title: Text(
          _strings.fuelEfficiency,
          style: TextStyle(color: _ink, fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            _screenPadding,
            _space8,
            _screenPadding,
            _space28,
          ),
          children: [
            Text(
              widget.vehicleName,
              style: TextStyle(
                color: _ink,
                fontSize: 28,
                fontWeight: FontWeight.w900,
              ),
            ),
            if (widget.vehicleModel.isNotEmpty) ...[
              const SizedBox(height: _space4),
              Text(
                widget.vehicleModel,
                style: TextStyle(color: _muted, fontSize: 14),
              ),
            ],
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _EfficiencyStatTile(
                    label: _strings.average,
                    value: average == null
                        ? '--'
                        : _formatEfficiencyValue(average),
                    unit: _efficiencyUnit,
                    onTap: points.isEmpty
                        ? null
                        : () => _openRecords([
                            for (final point in points) ...[
                              point.previous,
                              point.record,
                            ],
                          ]),
                  ),
                ),
                const SizedBox(width: _tileGap),
                Expanded(
                  child: _EfficiencyStatTile(
                    label: _strings.previous,
                    value: latest == null
                        ? '--'
                        : _formatEfficiencyValue(latest.value),
                    unit: _efficiencyUnit,
                    onTap: latest == null
                        ? null
                        : () => _openRecords([latest.previous, latest.record]),
                  ),
                ),
                const SizedBox(width: _tileGap),
                Expanded(
                  child: _EfficiencyStatTile(
                    label: _strings.best,
                    value: best == null
                        ? '--'
                        : _formatEfficiencyValue(best.value),
                    unit: _efficiencyUnit,
                    onTap: best == null
                        ? null
                        : () => _openRecords([best.previous, best.record]),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(_cardPadding),
              decoration: BoxDecoration(
                color: _panel,
                borderRadius: BorderRadius.circular(_radiusSm),
                border: Border.all(color: _line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _strings.trend,
                          style: TextStyle(
                            color: _ink,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      Text(
                        _strings.fullTankReferenceCount(
                          fullTankCount,
                          referenceCount,
                        ),
                        style: TextStyle(
                          color: _muted,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (points.isEmpty)
                    Padding(
                      padding: EdgeInsets.symmetric(vertical: 32),
                      child: Center(
                        child: Text(
                          _strings.efficiencyEmptyHint,
                          style: TextStyle(color: _muted),
                        ),
                      ),
                    )
                  else
                    _EfficiencyTrendChart(points: points),
                  const SizedBox(height: 12),
                  Text(
                    _strings.efficiencyRuleNote,
                    style: TextStyle(color: _muted, fontSize: 12, height: 1.45),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Text(
              _strings.recordsByFill,
              style: TextStyle(
                color: _ink,
                fontSize: 20,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: _tileGap),
            if (recentPoints.isEmpty)
              Text(
                _strings.noEfficiencyRecords,
                style: TextStyle(color: _muted),
              )
            else
              for (final point in recentPoints) ...[
                _EfficiencyPointTile(
                  point: point,
                  onTap: () => _openRecords([point.previous, point.record]),
                ),
                const SizedBox(height: _tileGap),
              ],
          ],
        ),
      ),
    );
  }
}

class _EfficiencyStatTile extends StatelessWidget {
  const _EfficiencyStatTile({
    required this.label,
    required this.value,
    required this.unit,
    this.onTap,
  });

  final String label;
  final String value;
  final String unit;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _panel,
      borderRadius: BorderRadius.circular(_radiusSm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(_radiusSm),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _panel,
            borderRadius: BorderRadius.circular(_radiusSm),
            border: Border.all(color: _line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(color: _muted, fontSize: 12)),
              const SizedBox(height: _space8),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: RichText(
                  maxLines: 1,
                  text: TextSpan(
                    style: _appTextStyle(context, color: _ink),
                    children: [
                      TextSpan(
                        text: value,
                        style: _appTextStyle(
                          context,
                          color: _ink,
                          fontSize: 25,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      TextSpan(
                        text: ' $unit',
                        style: _appTextStyle(
                          context,
                          color: _muted,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EfficiencyTrendChart extends StatelessWidget {
  const _EfficiencyTrendChart({required this.points});

  final List<_EfficiencyPoint> points;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 172,
      width: double.infinity,
      child: CustomPaint(painter: _EfficiencyChartPainter(points)),
    );
  }
}

class _EfficiencyChartPainter extends CustomPainter {
  const _EfficiencyChartPainter(this.points);

  final List<_EfficiencyPoint> points;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) {
      return;
    }

    var minValue = points.first.value;
    var maxValue = points.first.value;
    for (final point in points) {
      if (point.value < minValue) {
        minValue = point.value;
      }
      if (point.value > maxValue) {
        maxValue = point.value;
      }
    }
    if ((maxValue - minValue).abs() < 0.2) {
      minValue -= 0.5;
      maxValue += 0.5;
    }

    final chart = Rect.fromLTWH(8, 10, size.width - 16, size.height - 30);
    final gridPaint = Paint()
      ..color = _line
      ..strokeWidth = 1;
    for (var index = 0; index < 4; index += 1) {
      final y = chart.top + chart.height * index / 3;
      canvas.drawLine(Offset(chart.left, y), Offset(chart.right, y), gridPaint);
    }

    Offset pointOffset(int index) {
      final x = points.length == 1
          ? chart.center.dx
          : chart.left + chart.width * index / (points.length - 1);
      final normalized =
          (points[index].value - minValue) / (maxValue - minValue);
      final y = chart.bottom - chart.height * normalized;
      return Offset(x, y);
    }

    if (points.length > 1) {
      final path = Path()..moveTo(pointOffset(0).dx, pointOffset(0).dy);
      for (var index = 1; index < points.length; index += 1) {
        final offset = pointOffset(index);
        path.lineTo(offset.dx, offset.dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = _blue
          ..strokeWidth = 3
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    for (var index = 0; index < points.length; index += 1) {
      final offset = pointOffset(index);
      canvas.drawCircle(
        offset,
        points[index].isFullTankMethod ? 5.5 : 4.5,
        Paint()
          ..color = points[index].isFullTankMethod ? _blue : _muted
          ..style = PaintingStyle.fill,
      );
      canvas.drawCircle(
        offset,
        points[index].isFullTankMethod ? 5.5 : 4.5,
        Paint()
          ..color = _luxuryBlack
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    }
  }

  @override
  bool shouldRepaint(_EfficiencyChartPainter oldDelegate) {
    return oldDelegate.points != points;
  }
}

class _EfficiencyPointTile extends StatelessWidget {
  const _EfficiencyPointTile({required this.point, this.onTap});

  final _EfficiencyPoint point;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final distance = point.record.odometerKm - point.previous.odometerKm;
    return Material(
      color: _panel,
      borderRadius: BorderRadius.circular(_radiusSm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(_radiusSm),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: _panel,
            borderRadius: BorderRadius.circular(_radiusSm),
            border: Border.all(color: _line),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: (point.isFullTankMethod ? _blue : _muted).withValues(
                    alpha: 0.12,
                  ),
                  borderRadius: BorderRadius.circular(21),
                ),
                child: Icon(
                  point.isFullTankMethod
                      ? Icons.local_gas_station
                      : Icons.speed_outlined,
                  color: point.isFullTankMethod ? _blue : _muted,
                ),
              ),
              const SizedBox(width: _tileGap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_formatDateShort(point.record.date)}  ${_formatEfficiency(point.value)}',
                      style: TextStyle(
                        color: _ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: _space4),
                    Text(
                      '${_formatDistance(distance)} ・ ${_formatVolume(point.record.liters)}',
                      style: TextStyle(color: _muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Text(
                point.isFullTankMethod
                    ? _strings.fullTankMethod
                    : _strings.reference,
                style: TextStyle(
                  color: point.isFullTankMethod ? _blue : _muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class SummaryPage extends StatefulWidget {
  const SummaryPage({
    super.key,
    required this.records,
    required this.cars,
    this.maintenance = const [],
    this.onEditRecord,
    this.onEditMaintenance,
  });

  final List<FuelRecord> records;
  final List<CarProfile> cars;
  final List<MaintenanceCost> maintenance;
  final Future<Object?> Function(FuelRecord record)? onEditRecord;
  final Future<Object?> Function({
    MaintenanceCost? existing,
    String? carId,
    MaintenanceKind? kind,
  })?
  onEditMaintenance;

  @override
  State<SummaryPage> createState() => _SummaryPageState();
}

class _SummaryPageState extends State<SummaryPage> {
  SpendPeriod _period = SpendPeriod.year;

  Future<Object?> _editRecord(FuelRecord record) async {
    final result = await widget.onEditRecord?.call(record);
    if (mounted) {
      setState(() {});
    }
    return result;
  }

  Future<Object?> _editMaintenance({
    MaintenanceCost? existing,
    String? carId,
    MaintenanceKind? kind,
  }) async {
    final result = await widget.onEditMaintenance?.call(
      existing: existing,
      carId: carId,
      kind: kind,
    );
    if (mounted) {
      setState(() {});
    }
    return result;
  }

  void _openMonthItems(MonthCategoryTotals month) {
    final now = DateTime(month.year, month.month, 1);
    final fuel = widget.records
        .where(
          (record) =>
              record.date.year == month.year &&
              record.date.month == month.month,
        )
        .toList();
    final costs = widget.maintenance.where((cost) {
      return maintenanceOccurrenceCount(
            cost,
            DateTime(month.year, month.month, 1),
            DateTime(month.year, month.month + 1, 1),
          ) >
          0;
    }).toList();
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => _CostItemsPage(
          title: _monthSpendLabel(month, _period, DateTime.now()),
          subtitle: _strings.periodLabel(SpendPeriod.month, now),
          fuel: fuel,
          costs: costs,
          period: SpendPeriod.month,
          now: now,
          carName: (id) {
            final matches = widget.cars.where((car) => car.id == id);
            return matches.isEmpty ? id : matches.first.name;
          },
          onEditFuel: widget.onEditRecord == null
              ? null
              : (record) async {
                  final result = await _editRecord(record);
                  return result;
                },
          onEditCost: widget.onEditMaintenance == null
              ? null
              : (existing) => _editMaintenance(existing: existing),
        ),
      ),
    );
  }

  void _openSummaryItems({
    required String title,
    bool fuelOnly = false,
    bool receiptsOnly = false,
    String? carId,
  }) {
    final now = DateTime.now();
    final fuel = widget.records.where((record) {
      final carMatches =
          carId == null ||
          widget.cars.any(
            (car) => car.id == carId && car.matchesRecord(record),
          );
      return carMatches &&
          recordInSpendPeriod(record, _period, now) &&
          (!receiptsOnly || record.hasReceipt);
    }).toList();
    final costs = fuelOnly || receiptsOnly
        ? const <MaintenanceCost>[]
        : widget.maintenance.where((cost) {
            final carMatches = carId == null || cost.carId == carId;
            return carMatches &&
                maintenanceOccurrencesInPeriod(cost, _period, now) > 0;
          }).toList();
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => _CostItemsPage(
          title: title,
          subtitle: _strings.periodLabel(_period, now),
          fuel: fuel,
          costs: costs,
          period: _period,
          now: now,
          carName: (id) {
            final matches = widget.cars.where((car) => car.id == id);
            return matches.isEmpty ? id : matches.first.name;
          },
          onEditFuel: widget.onEditRecord == null ? null : _editRecord,
          onEditCost: widget.onEditMaintenance == null
              ? null
              : (existing) => _editMaintenance(existing: existing),
        ),
      ),
    );
  }

  void _openDetail({
    required CategorySpend spend,
    required String periodLabel,
    String? vehicleName,
  }) {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => _CategoryDetailPage(
          category: spend.category,
          periodLabel: periodLabel,
          vehicleName: vehicleName,
          records: spend.records,
          onEditRecord: widget.onEditRecord == null ? null : _editRecord,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final periodRecords = widget.records
        .where((record) => recordInSpendPeriod(record, _period, now))
        .toList();
    final fuelTotal = periodRecords.fold<int>(
      0,
      (total, record) => total + record.amountYen,
    );
    final runningTotal = maintenanceTotalInPeriod(
      widget.maintenance,
      _period,
      now,
    );
    final periodTotal = fuelTotal + runningTotal;
    final periodLiters = periodRecords.fold<double>(
      0,
      (total, record) => total + record.liters,
    );
    final receiptCount = periodRecords
        .where((record) => record.hasReceipt)
        .length;
    final spends = categorySpendOf(periodRecords);
    final periodLabel = _strings.periodLabel(_period, now);
    final months = monthCategoryTotalsOf(
      widget.records,
      _period,
      now,
      maintenance: widget.maintenance,
    );
    final maxMonthly = months.fold<int>(
      1,
      (max, month) => month.totalYen > max ? month.totalYen : max,
    );

    return Scaffold(
      backgroundColor: _luxuryBlack,
      appBar: AppBar(
        backgroundColor: _luxuryBlack,
        surfaceTintColor: _luxuryBlack,
        title: Text(
          _strings.summary,
          style: TextStyle(color: _ink, fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            _screenPadding,
            _tileGap,
            _screenPadding,
            _space28,
          ),
          children: [
            _SpendPeriodToggle(
              selected: _period,
              includeAll: true,
              onChanged: (period) => setState(() => _period = period),
            ),
            if (_period == SpendPeriod.all) ...[
              const SizedBox(height: _space8),
              Text(
                _strings.openEndedRule,
                style: TextStyle(color: _muted, fontSize: 12, height: 1.4),
              ),
            ],
            const SizedBox(height: _tileGap),
            Row(
              children: [
                Expanded(
                  child: _SummaryMetric(
                    label: periodLabel,
                    value: _formatYen(periodTotal),
                    onTap: () => _openSummaryItems(title: periodLabel),
                  ),
                ),
                const SizedBox(width: _tileGap),
                Expanded(
                  child: _SummaryMetric(
                    label: _strings.fuelAmount,
                    value: _formatVolume(periodLiters),
                    onTap: () => _openSummaryItems(
                      title: _strings.fuelAmount,
                      fuelOnly: true,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: _tileGap),
            _SummaryMetric(
              label: _strings.receipts,
              value: _strings.receiptCount(receiptCount),
              onTap: () => _openSummaryItems(
                title: _strings.receipts,
                receiptsOnly: true,
              ),
            ),
            const SizedBox(height: _space8),
            Text(
              '${_strings.fuelCost} ${_formatYen(fuelTotal)} · ${_strings.maintenance} ${_formatYen(runningTotal)}',
              style: TextStyle(color: _muted, fontSize: 12),
            ),
            const SizedBox(height: _sectionGap),
            _MaintenancePanel(
              costs: widget.maintenance,
              period: _period,
              now: now,
              onAdd: widget.onEditMaintenance == null
                  ? null
                  : () => _editMaintenance(),
              onOpenKind: (kind) {
                Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (context) => _MaintenanceDetailPage(
                      kind: kind,
                      period: _period,
                      now: now,
                      costs: widget.maintenance
                          .where((cost) => cost.kind == kind)
                          .toList(),
                      carName: (id) {
                        final matches = widget.cars.where(
                          (car) => car.id == id,
                        );
                        return matches.isEmpty ? id : matches.first.name;
                      },
                      onEdit: widget.onEditMaintenance == null
                          ? null
                          : (existing) => _editMaintenance(existing: existing),
                      onAdd: widget.onEditMaintenance == null
                          ? null
                          : () => _editMaintenance(kind: kind),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: _sectionGap),
            _SettingsSectionTitle(_strings.byCategory),
            for (final spend in spends) ...[
              _CategorySpendTile(
                spend: spend,
                onTap: () =>
                    _openDetail(spend: spend, periodLabel: periodLabel),
              ),
              const SizedBox(height: _tileGap),
            ],
            const SizedBox(height: _sectionGap - _tileGap),
            _SettingsSectionTitle(_strings.byVehicle),
            for (final car in widget.cars)
              _CarSummaryTile(
                car: car,
                records: periodRecords.where(car.matchesRecord).toList(),
                costs: widget.maintenance
                    .where((cost) => cost.carId == car.id)
                    .toList(),
                period: _period,
                now: now,
                periodLabel: periodLabel,
                onOpen: (spend) => _openDetail(
                  spend: spend,
                  periodLabel: periodLabel,
                  vehicleName: car.name,
                ),
                onOpenFuel: () => _openSummaryItems(
                  title: car.name,
                  fuelOnly: true,
                  carId: car.id,
                ),
                onOpenTotal: () =>
                    _openSummaryItems(title: car.name, carId: car.id),
                onOpenMaintenance: (kind) {
                  Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (context) => _MaintenanceDetailPage(
                        kind: kind,
                        period: _period,
                        now: now,
                        vehicleName: car.name,
                        costs: widget.maintenance
                            .where(
                              (cost) =>
                                  cost.kind == kind && cost.carId == car.id,
                            )
                            .toList(),
                        carName: (_) => car.name,
                        onEdit: widget.onEditMaintenance == null
                            ? null
                            : (existing) => _editMaintenance(
                                existing: existing,
                                carId: car.id,
                              ),
                        onAdd: widget.onEditMaintenance == null
                            ? null
                            : () => _editMaintenance(carId: car.id, kind: kind),
                      ),
                    ),
                  );
                },
              ),
            if (months.isNotEmpty) ...[
              const SizedBox(height: _sectionGap),
              _SettingsSectionTitle(_strings.monthlyFuelCost),
              Container(
                padding: const EdgeInsets.all(_cardPadding),
                decoration: BoxDecoration(
                  color: _panel,
                  borderRadius: BorderRadius.circular(_radiusSm),
                ),
                child: Column(
                  children: [
                    const _CategoryLegend(),
                    const SizedBox(height: _tileGap),
                    for (final month in months)
                      _MonthCategoryBar(
                        label: _monthSpendLabel(month, _period, now),
                        totals: month,
                        maxTotal: maxMonthly,
                        onTap: () => _openMonthItems(month),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({required this.label, required this.value, this.onTap});

  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _panel,
      borderRadius: BorderRadius.circular(_radiusSm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(_radiusSm),
        child: Container(
          padding: const EdgeInsets.all(_cardPadding),
          decoration: BoxDecoration(
            color: _panel,
            borderRadius: BorderRadius.circular(_radiusSm),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: TextStyle(color: _muted)),
              const SizedBox(height: _space8),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: TextStyle(
                    color: _ink,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  const _MetricRow({required this.label, required this.value, this.onTap});

  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(bottom: _tileGap),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(color: _muted, fontWeight: FontWeight.w700),
              ),
            ),
            Text(
              value,
              style: TextStyle(
                color: _ink,
                fontWeight: FontWeight.w900,
                fontFamily: _displayFont,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

String _monthSpendLabel(
  MonthCategoryTotals month,
  SpendPeriod period,
  DateTime now,
) {
  if (period == SpendPeriod.all && month.year != now.year) {
    return _strings.isJapanese
        ? '${month.year}年${month.month}月'
        : '${month.year}/${month.month}';
  }
  return _formatMonthLabel(month.month);
}

class _CategoryLegend extends StatelessWidget {
  const _CategoryLegend();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 4,
      children: [
        for (final category in ExpenseCategory.values)
          _LegendDot(color: categoryAccent(category), label: category.label),
        _LegendDot(color: _deepRed, label: _strings.maintenance),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            color: _muted,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _MonthCategoryBar extends StatelessWidget {
  const _MonthCategoryBar({
    required this.label,
    required this.totals,
    required this.maxTotal,
    this.onTap,
  });

  final String label;
  final MonthCategoryTotals totals;
  final int maxTotal;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final total = totals.totalYen;
    final scale = maxTotal <= 0 ? 1 : maxTotal;
    final remainder = scale - total;
    return Padding(
      padding: const EdgeInsets.only(bottom: _tileGap),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(_radiusSm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(color: _muted, fontSize: 12),
                  ),
                ),
                Text(
                  _formatYen(total),
                  style: TextStyle(
                    color: _ink,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(_radiusPill),
              child: SizedBox(
                height: 10,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ColoredBox(color: _line),
                    if (total > 0)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final category in ExpenseCategory.values)
                            if (totals.yenFor(category) > 0)
                              Expanded(
                                flex: totals.yenFor(category),
                                child: ColoredBox(
                                  color: categoryAccent(category),
                                  isAntiAlias: false,
                                ),
                              ),
                          if (totals.maintenanceYen > 0)
                            Expanded(
                              flex: totals.maintenanceYen,
                              child: ColoredBox(
                                color: _deepRed,
                                isAntiAlias: false,
                              ),
                            ),
                          if (remainder > 0)
                            Expanded(
                              flex: remainder,
                              child: const SizedBox.shrink(),
                            ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
            if (total > 0) ...[
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                runSpacing: 2,
                children: [
                  for (final category in ExpenseCategory.values)
                    if (totals.yenFor(category) > 0)
                      Text(
                        '${category.label} ${_formatYen(totals.yenFor(category))}',
                        style: TextStyle(
                          color: categoryAccent(category),
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                  for (final entry in totals.maintenanceByKind.entries)
                    if (entry.value > 0)
                      Text(
                        '${entry.key.label} ${_formatYen(entry.value)}',
                        style: TextStyle(
                          color: _deepRed,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CarSummaryTile extends StatelessWidget {
  const _CarSummaryTile({
    required this.car,
    required this.records,
    required this.costs,
    required this.period,
    required this.now,
    required this.periodLabel,
    required this.onOpen,
    required this.onOpenMaintenance,
    required this.onOpenFuel,
    required this.onOpenTotal,
  });

  final CarProfile car;
  final List<FuelRecord> records;
  final List<MaintenanceCost> costs;
  final SpendPeriod period;
  final DateTime now;
  final String periodLabel;
  final ValueChanged<CategorySpend> onOpen;
  final ValueChanged<MaintenanceKind> onOpenMaintenance;
  final VoidCallback onOpenFuel;
  final VoidCallback onOpenTotal;

  @override
  Widget build(BuildContext context) {
    final fuel = records.fold<int>(0, (sum, record) => sum + record.amountYen);
    final running = maintenanceTotalInPeriod(costs, period, now, carId: car.id);
    final liters = records.fold<double>(
      0,
      (sum, record) => sum + record.liters,
    );
    return _SettingsTile(
      icon: Icons.directions_car_outlined,
      title: car.name,
      subtitle:
          '${car.model.isEmpty ? _strings.noModel : car.model} ・ ${_strings.recordTimes(records.length)} ・ ${_formatVolume(liters)} ・ ${_formatYen(fuel + running)}',
      trailing: Icons.chevron_right,
      onTap: () => _showCarSummary(
        context,
        fuel: fuel,
        running: running,
        liters: liters,
      ),
    );
  }

  void _showCarSummary(
    BuildContext context, {
    required int fuel,
    required int running,
    required double liters,
  }) {
    final spends = categorySpendOf(records);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: _luxuryBlack,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            _screenPadding,
            _space4,
            _screenPadding,
            _space24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                car.name,
                style: TextStyle(
                  color: _ink,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: _space4),
              Text(
                '${car.model.isEmpty ? _strings.noModel : car.model} ・ $periodLabel',
                style: TextStyle(color: _muted, height: 1.4),
              ),
              const SizedBox(height: _space16),
              _MetricRow(
                label: _strings.recordCount,
                value: _strings.count(records.length),
                onTap: () {
                  Navigator.pop(context);
                  onOpenFuel();
                },
              ),
              _MetricRow(
                label: _strings.totalVolume,
                value: _formatVolume(liters),
                onTap: () {
                  Navigator.pop(context);
                  onOpenFuel();
                },
              ),
              _MetricRow(
                label: _strings.totalCost,
                value: _formatYen(fuel + running),
                onTap: () {
                  Navigator.pop(context);
                  onOpenTotal();
                },
              ),
              _MetricRow(label: _strings.fuelCost, value: _formatYen(fuel)),
              _MetricRow(
                label: _strings.maintenance,
                value: _formatYen(running),
              ),
              const SizedBox(height: _space8),
              for (final spend in spends) ...[
                _CategorySpendTile(
                  spend: spend,
                  onTap: () {
                    Navigator.pop(context);
                    onOpen(spend);
                  },
                ),
                const SizedBox(height: _tileGap),
              ],
              const SizedBox(height: _space8),
              _MaintenancePanel(
                costs: costs,
                period: period,
                now: now,
                onAdd: null,
                onOpenKind: (kind) {
                  Navigator.pop(context);
                  onOpenMaintenance(kind);
                },
              ),
              const SizedBox(height: _space4),
              FilledButton(
                onPressed: () => Navigator.pop(context),
                style: FilledButton.styleFrom(
                  backgroundColor: _blue,
                  foregroundColor: _onAccent,
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(_radiusSm),
                  ),
                ),
                child: Text(_strings.close),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SpendPeriodToggle extends StatelessWidget {
  const _SpendPeriodToggle({
    required this.selected,
    required this.onChanged,
    this.includeAll = false,
    this.expand = true,
  });

  final SpendPeriod selected;
  final ValueChanged<SpendPeriod> onChanged;
  final bool includeAll;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final periods = [
      SpendPeriod.month,
      SpendPeriod.year,
      if (includeAll) SpendPeriod.all,
    ];
    return Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      children: [
        for (final period in periods) ...[
          if (expand)
            Expanded(child: _periodChip(period))
          else
            SizedBox(width: 64, child: _periodChip(period)),
          if (period != periods.last) const SizedBox(width: _space8),
        ],
      ],
    );
  }

  Widget _periodChip(SpendPeriod period) {
    return _ExpenseChoiceChip(
      label: switch (period) {
        SpendPeriod.month => _strings.thisMonth,
        SpendPeriod.year => _strings.thisYear,
        SpendPeriod.all => _strings.allPeriods,
      },
      selected: selected == period,
      onTap: () => onChanged(period),
    );
  }
}

class _CategoryTotalStrip extends StatelessWidget {
  const _CategoryTotalStrip({
    required this.period,
    required this.spends,
    required this.onPeriodChanged,
    required this.onOpen,
  });

  final SpendPeriod period;
  final List<CategorySpend> spends;
  final ValueChanged<SpendPeriod> onPeriodChanged;
  final ValueChanged<CategorySpend> onOpen;

  @override
  Widget build(BuildContext context) {
    final title = period == SpendPeriod.month
        ? _strings.thisMonthCategory
        : _strings.thisYearCategory;
    return Container(
      padding: const EdgeInsets.all(_cardPadding),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(_radiusSm),
        border: Border.all(color: _line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: _ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              _SpendPeriodToggle(
                selected: period,
                expand: false,
                onChanged: onPeriodChanged,
              ),
            ],
          ),
          const SizedBox(height: _tileGap),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final spend in spends) ...[
                Expanded(
                  child: _CategoryAmountButton(
                    spend: spend,
                    onTap: () => onOpen(spend),
                  ),
                ),
                if (spend != spends.last) const SizedBox(width: _space8),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _CategoryAmountButton extends StatelessWidget {
  const _CategoryAmountButton({required this.spend, required this.onTap});

  final CategorySpend spend;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final showDeductible =
        spend.category == ExpenseCategory.split && spend.count > 0;
    return Material(
      color: _panelSoft,
      borderRadius: BorderRadius.circular(_radiusSm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(_radiusSm),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                spend.category.label,
                style: TextStyle(
                  color: _muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: _space4),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  _formatYen(spend.grossYen),
                  style: TextStyle(
                    color: _ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                showDeductible
                    ? '${_strings.deductibleShort} ${_formatYen(spend.deductibleYen)}'
                    : _strings.recordTimes(spend.count),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: _muted, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategorySpendTile extends StatelessWidget {
  const _CategorySpendTile({required this.spend, required this.onTap});

  final CategorySpend spend;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final showDeductible =
        spend.category != ExpenseCategory.personal && spend.deductibleYen > 0;
    final subtitle = showDeductible
        ? '${_strings.recordTimes(spend.count)} ・ ${_strings.deductibleAmount} ${_formatYen(spend.deductibleYen)}'
        : _strings.recordTimes(spend.count);
    return Material(
      color: _panel,
      borderRadius: BorderRadius.circular(_radiusSm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(_radiusSm),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      spend.category.label,
                      style: TextStyle(
                        color: _ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: _space4),
                    Text(
                      subtitle,
                      style: TextStyle(color: _muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: _space8),
              Text(
                _formatYen(spend.grossYen),
                style: TextStyle(
                  color: _ink,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(width: _space4),
              Icon(Icons.chevron_right, color: _muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryDetailPage extends StatefulWidget {
  const _CategoryDetailPage({
    required this.category,
    required this.periodLabel,
    required this.records,
    this.vehicleName,
    this.onEditRecord,
  });

  final ExpenseCategory category;
  final String periodLabel;
  final String? vehicleName;
  final List<FuelRecord> records;
  final Future<Object?> Function(FuelRecord record)? onEditRecord;

  @override
  State<_CategoryDetailPage> createState() => _CategoryDetailPageState();
}

class _CategoryDetailPageState extends State<_CategoryDetailPage> {
  late final List<FuelRecord> _records = List<FuelRecord>.of(widget.records);

  int get _grossYen =>
      _records.fold(0, (sum, record) => sum + record.amountYen);

  int get _deductibleYen =>
      _records.fold(0, (sum, record) => sum + record.deductibleAmountYen);

  Future<void> _edit(FuelRecord record) async {
    final onEdit = widget.onEditRecord;
    if (onEdit == null) {
      return;
    }
    final result = await onEdit(record);
    if (!mounted || result == null) {
      return;
    }
    setState(() {
      final index = _records.indexOf(record);
      if (index < 0) {
        return;
      }
      if (result is FuelRecord) {
        if (result.expenseCategory == widget.category) {
          _records[index] = result;
          _records.sort((a, b) => b.date.compareTo(a.date));
        } else {
          _records.removeAt(index);
        }
      } else if (result is _DeleteRecordAction) {
        _records.removeAt(index);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final showDeductible = widget.category != ExpenseCategory.personal;
    final scope = widget.vehicleName == null
        ? widget.periodLabel
        : '${widget.vehicleName} ・ ${widget.periodLabel}';
    return Scaffold(
      backgroundColor: _luxuryBlack,
      appBar: AppBar(
        backgroundColor: _luxuryBlack,
        surfaceTintColor: _luxuryBlack,
        title: Text(
          widget.category.label,
          style: TextStyle(color: _ink, fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            _screenPadding,
            _tileGap,
            _screenPadding,
            _space28,
          ),
          children: [
            Text(scope, style: TextStyle(color: _muted, fontSize: 13)),
            const SizedBox(height: _tileGap),
            Row(
              children: [
                Expanded(
                  child: _SummaryMetric(
                    label: _strings.totalCost,
                    value: _formatYen(_grossYen),
                  ),
                ),
                const SizedBox(width: _tileGap),
                Expanded(
                  child: _SummaryMetric(
                    label: showDeductible
                        ? _strings.deductibleAmount
                        : _strings.recordCount,
                    value: showDeductible
                        ? _formatYen(_deductibleYen)
                        : _strings.count(_records.length),
                  ),
                ),
              ],
            ),
            if (showDeductible) ...[
              const SizedBox(height: _tileGap),
              _SummaryMetric(
                label: _strings.recordCount,
                value: _strings.count(_records.length),
              ),
            ],
            const SizedBox(height: _sectionGap),
            _SettingsSectionTitle(_strings.fuelHistory),
            if (widget.onEditRecord != null)
              Padding(
                padding: const EdgeInsets.only(bottom: _tileGap),
                child: Text(
                  _strings.editFromDetail,
                  style: TextStyle(color: _muted, fontSize: 12),
                ),
              ),
            if (_records.isEmpty)
              Text(
                _strings.noCategoryRecords,
                style: TextStyle(color: _muted, height: 1.4),
              )
            else
              for (final record in _records) ...[
                _CategoryFillTile(
                  record: record,
                  onTap: widget.onEditRecord == null
                      ? null
                      : () => _edit(record),
                ),
                const SizedBox(height: _tileGap),
              ],
          ],
        ),
      ),
    );
  }
}

class _CategoryFillTile extends StatelessWidget {
  const _CategoryFillTile({required this.record, this.onTap});

  final FuelRecord record;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _panel,
      borderRadius: BorderRadius.circular(_radiusSm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(_radiusSm),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${_formatDateShort(record.date)} ${record.carName}',
                      style: TextStyle(
                        color: _ink,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: _space4),
                    Text(
                      '${_formatVolume(record.liters)} ・ ${record.categoryBadgeLabel}',
                      style: TextStyle(color: _muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: _space8),
              Text(
                _formatYen(record.amountYen),
                style: TextStyle(color: _ink, fontWeight: FontWeight.w900),
              ),
              if (onTap != null) ...[
                const SizedBox(width: _space4),
                Icon(Icons.chevron_right, color: _muted),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DeleteRecordAction {
  const _DeleteRecordAction();
}

class _FullTankBadge extends StatelessWidget {
  const _FullTankBadge({required this.isFullTank});

  final bool isFullTank;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: _space8,
        vertical: _space4,
      ),
      decoration: BoxDecoration(
        color: (isFullTank ? _blue : _muted).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(_radiusPill),
      ),
      child: Text(
        isFullTank ? _strings.fullTank : _strings.reference,
        style: TextStyle(
          color: isFullTank ? _blue : _muted,
          fontWeight: FontWeight.w800,
          fontSize: 11,
        ),
      ),
    );
  }
}

class _PressableScale extends StatefulWidget {
  const _PressableScale({
    required this.onTap,
    required this.child,
    this.haptic = _TapHaptic.selection,
    this.pressedScale = 0.96,
  });

  final VoidCallback onTap;
  final Widget child;
  final _TapHaptic haptic;
  final double pressedScale;

  @override
  State<_PressableScale> createState() => _PressableScaleState();
}

class _PressableScaleState extends State<_PressableScale> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) {
      return;
    }
    setState(() => _pressed = value);
  }

  void _handleTap() {
    _playTapHaptic(widget.haptic);
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _setPressed(true),
      onTapCancel: () => _setPressed(false),
      onTapUp: (_) => _setPressed(false),
      onTap: _handleTap,
      child: AnimatedScale(
        scale: _pressed ? widget.pressedScale : 1,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: AnimatedOpacity(
          opacity: _pressed ? 0.86 : 1,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOutCubic,
          child: widget.child,
        ),
      ),
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _PressableScale(
      onTap: onTap,
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: _panelSoft,
          borderRadius: BorderRadius.circular(21),
          border: Border.all(color: _blue.withValues(alpha: 0.14)),
        ),
        child: Icon(icon, color: _blue, size: 21),
      ),
    );
  }
}

class _MaintenancePanel extends StatelessWidget {
  const _MaintenancePanel({
    required this.costs,
    required this.period,
    required this.now,
    required this.onOpenKind,
    this.onAdd,
  });

  final List<MaintenanceCost> costs;
  final SpendPeriod period;
  final DateTime now;
  final ValueChanged<MaintenanceKind> onOpenKind;
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    final kinds = [
      for (final kind in MaintenanceKind.values)
        if (costs.any((cost) => cost.kind == kind)) kind,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: _SettingsSectionTitle(_strings.maintenance)),
            if (onAdd != null)
              TextButton(
                onPressed: onAdd,
                child: Text(_strings.addMaintenance),
              ),
          ],
        ),
        if (kinds.isEmpty)
          Text(
            _strings.noMaintenanceItems,
            style: TextStyle(color: _muted, height: 1.4),
          )
        else
          for (final kind in kinds) ...[
            _MaintenanceKindTile(
              kind: kind,
              costs: costs.where((cost) => cost.kind == kind).toList(),
              period: period,
              now: now,
              onTap: () => onOpenKind(kind),
            ),
            const SizedBox(height: _tileGap),
          ],
      ],
    );
  }
}

class _MaintenanceKindTile extends StatelessWidget {
  const _MaintenanceKindTile({
    required this.kind,
    required this.costs,
    required this.period,
    required this.now,
    required this.onTap,
  });

  final MaintenanceKind kind;
  final List<MaintenanceCost> costs;
  final SpendPeriod period;
  final DateTime now;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final total = maintenanceTotalInPeriod(costs, period, now);
    final occurrences = costs.fold<int>(
      0,
      (sum, cost) => sum + maintenanceOccurrencesInPeriod(cost, period, now),
    );
    return Material(
      color: _panel,
      borderRadius: BorderRadius.circular(_radiusSm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(_radiusSm),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      kind.label,
                      style: TextStyle(
                        color: _ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: _space4),
                    Text(
                      _strings.occurrenceTimes(occurrences),
                      style: TextStyle(color: _muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Text(
                _formatYen(total),
                style: TextStyle(
                  color: _ink,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(width: _space4),
              Icon(Icons.chevron_right, color: _muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _MaintenanceDetailPage extends StatefulWidget {
  const _MaintenanceDetailPage({
    required this.kind,
    required this.period,
    required this.now,
    required this.costs,
    required this.carName,
    this.vehicleName,
    this.onEdit,
    this.onAdd,
  });

  final MaintenanceKind kind;
  final SpendPeriod period;
  final DateTime now;
  final List<MaintenanceCost> costs;
  final String? vehicleName;
  final String Function(String carId) carName;
  final Future<Object?> Function(MaintenanceCost existing)? onEdit;
  final Future<Object?> Function()? onAdd;

  @override
  State<_MaintenanceDetailPage> createState() => _MaintenanceDetailPageState();
}

class _MaintenanceDetailPageState extends State<_MaintenanceDetailPage> {
  late final List<MaintenanceCost> _costs = List.of(widget.costs);

  void _apply(Object? result) {
    if (result is MaintenanceCost) {
      final index = _costs.indexWhere((cost) => cost.id == result.id);
      final inScope = result.kind == widget.kind;
      if (!inScope) {
        if (index >= 0) {
          _costs.removeAt(index);
        }
        return;
      }
      if (index >= 0) {
        _costs[index] = result;
      } else {
        _costs.add(result);
      }
    } else if (result is _DeleteMaintenanceAction) {
      _costs.removeWhere((cost) => cost.id == result.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = maintenanceTotalInPeriod(_costs, widget.period, widget.now);
    final periodLabel = _strings.periodLabel(widget.period, widget.now);
    final scope = widget.vehicleName == null
        ? periodLabel
        : '${widget.vehicleName} · $periodLabel';
    return Scaffold(
      backgroundColor: _luxuryBlack,
      appBar: AppBar(
        backgroundColor: _luxuryBlack,
        surfaceTintColor: _luxuryBlack,
        title: Text(
          widget.kind.label,
          style: TextStyle(color: _ink, fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            _screenPadding,
            _tileGap,
            _screenPadding,
            _space28,
          ),
          children: [
            Text(scope, style: TextStyle(color: _muted, fontSize: 13)),
            const SizedBox(height: _tileGap),
            _SummaryMetric(
              label: _strings.maintenance,
              value: _formatYen(total),
            ),
            const SizedBox(height: _sectionGap),
            if (widget.onAdd != null)
              Padding(
                padding: const EdgeInsets.only(bottom: _tileGap),
                child: OutlinedButton(
                  onPressed: () async {
                    final result = await widget.onAdd!.call();
                    if (!mounted || result == null) {
                      return;
                    }
                    setState(() => _apply(result));
                  },
                  child: Text(_strings.addMaintenance),
                ),
              ),
            if (_costs.isEmpty)
              Text(
                _strings.noMaintenanceItems,
                style: TextStyle(color: _muted, height: 1.4),
              )
            else
              for (final cost in _costs) ...[
                _MaintenanceItemTile(
                  cost: cost,
                  period: widget.period,
                  now: widget.now,
                  carName: widget.carName(cost.carId),
                  onTap: widget.onEdit == null
                      ? null
                      : () async {
                          final result = await widget.onEdit!.call(cost);
                          if (!mounted || result == null) {
                            return;
                          }
                          setState(() => _apply(result));
                        },
                ),
                const SizedBox(height: _tileGap),
              ],
          ],
        ),
      ),
    );
  }
}

class _MaintenanceItemTile extends StatelessWidget {
  const _MaintenanceItemTile({
    required this.cost,
    required this.period,
    required this.now,
    required this.carName,
    this.onTap,
  });

  final MaintenanceCost cost;
  final SpendPeriod period;
  final DateTime now;
  final String carName;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final count = maintenanceOccurrencesInPeriod(cost, period, now);
    final total = maintenanceAmountInPeriod(cost, period, now);
    return Material(
      color: _panel,
      borderRadius: BorderRadius.circular(_radiusSm),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(_radiusSm),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      cost.kind.label,
                      style: TextStyle(
                        color: _ink,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: _space4),
                    Text(
                      '$carName · ${cost.recurrence.label} · ${_strings.timesAmount(cost.amountYen, count)}',
                      style: TextStyle(color: _muted, fontSize: 12),
                    ),
                    if (cost.memo.isNotEmpty)
                      Text(
                        cost.memo,
                        style: TextStyle(color: _muted, fontSize: 12),
                      ),
                  ],
                ),
              ),
              Text(
                _formatYen(total),
                style: TextStyle(color: _ink, fontWeight: FontWeight.w900),
              ),
              if (onTap != null) ...[
                const SizedBox(width: _space4),
                Icon(Icons.chevron_right, color: _muted),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DeleteMaintenanceAction {
  const _DeleteMaintenanceAction(this.id);
  final String id;
}

class _MaintenanceEditorSheet extends StatefulWidget {
  const _MaintenanceEditorSheet({
    required this.cars,
    required this.proUnlocked,
    this.existing,
    this.initialCarId,
    this.initialKind = MaintenanceKind.insurance,
  });

  final List<CarProfile> cars;
  final bool proUnlocked;
  final MaintenanceCost? existing;
  final String? initialCarId;
  final MaintenanceKind initialKind;

  @override
  State<_MaintenanceEditorSheet> createState() =>
      _MaintenanceEditorSheetState();
}

class _MaintenanceEditorSheetState extends State<_MaintenanceEditorSheet> {
  final _formKey = GlobalKey<FormState>();
  late String _carId = _initialCarId();
  late MaintenanceKind _kind = widget.existing?.kind ?? widget.initialKind;
  late CostRecurrence _recurrence =
      widget.existing?.recurrence ?? CostRecurrence.monthly;
  late DateTime _startDate = widget.existing?.startDate ?? DateTime.now();
  late DateTime? _endDate = widget.existing?.endDate;
  late ExpenseCategory _expenseCategory = widget.proUnlocked
      ? widget.existing?.expenseCategory ?? ExpenseCategory.personal
      : ExpenseCategory.personal;
  late int _businessUsePercent = widget.proUnlocked
      ? widget.existing?.businessUsePercent ?? 0
      : 0;
  late final TextEditingController _amountController = TextEditingController(
    text: widget.existing == null ? '' : widget.existing!.amountYen.toString(),
  );
  late final TextEditingController _memoController = TextEditingController(
    text: widget.existing?.memo ?? '',
  );

  String _initialCarId() {
    final existing = widget.existing?.carId;
    if (existing != null && widget.cars.any((car) => car.id == existing)) {
      return existing;
    }
    final initial = widget.initialCarId;
    if (initial != null && widget.cars.any((car) => car.id == initial)) {
      return initial;
    }
    return widget.cars.first.id;
  }

  CarProfile get _car => widget.cars.firstWhere((car) => car.id == _carId);

  int? get _amount => _parseUserNumber(_amountController.text)?.round();

  int get _effectivePercent {
    return switch (_expenseCategory) {
      ExpenseCategory.personal => 0,
      ExpenseCategory.business => 100,
      ExpenseCategory.split => _businessUsePercent.clamp(1, 99).toInt(),
    };
  }

  @override
  void dispose() {
    _amountController.dispose();
    _memoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 8, 20, bottom + 24),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.existing == null
                          ? _strings.addMaintenance
                          : _strings.editMaintenance,
                      style: TextStyle(
                        color: _ink,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  FilledButton(onPressed: _save, child: Text(_strings.save)),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                _strings.maintenanceKind,
                style: TextStyle(color: _muted, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final kind in MaintenanceKind.values)
                    _ExpenseChoiceChip(
                      label: kind.label,
                      selected: _kind == kind,
                      onTap: () => setState(() => _kind = kind),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                _strings.recurrence,
                style: TextStyle(color: _muted, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (final recurrence in CostRecurrence.values) ...[
                    Expanded(
                      child: _ExpenseChoiceChip(
                        label: recurrence.label,
                        selected: _recurrence == recurrence,
                        onTap: () => setState(() => _recurrence = recurrence),
                      ),
                    ),
                    if (recurrence != CostRecurrence.values.last)
                      const SizedBox(width: 8),
                  ],
                ],
              ),
              const SizedBox(height: 16),
              _NumberField(
                controller: _amountController,
                label: _strings.perOccurrence,
                prefix: '¥',
                integerOnly: true,
              ),
              const SizedBox(height: 12),
              _SelectionField(
                label: _strings.vehicle,
                value: _car.displayName,
                icon: Icons.directions_car_outlined,
                onTap: _pickCar,
              ),
              const SizedBox(height: 12),
              _SelectionField(
                label: _strings.firstDate,
                value: _formatDateFull(_startDate),
                icon: Icons.calendar_today_outlined,
                onTap: () => _pickDate(false),
              ),
              if (_recurrence != CostRecurrence.once) ...[
                const SizedBox(height: 12),
                _SelectionField(
                  label: _strings.endDate,
                  value: _endDate == null
                      ? _strings.noEndDate
                      : _formatDateFull(_endDate!),
                  icon: Icons.event_outlined,
                  onTap: () => _pickDate(true),
                ),
                if (_endDate != null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () => setState(() => _endDate = null),
                      child: Text(_strings.clearEndDate),
                    ),
                  )
                else
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      _strings.openEndedRule,
                      style: TextStyle(
                        color: _muted,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ),
              ],
              if (widget.proUnlocked) ...[
                const SizedBox(height: 12),
                _ExpenseSelector(
                  selected: _expenseCategory,
                  businessUsePercent: _effectivePercent,
                  amount: _amount,
                  onCategoryChanged: (category) {
                    setState(() {
                      _expenseCategory = category;
                      _businessUsePercent = switch (category) {
                        ExpenseCategory.personal => 0,
                        ExpenseCategory.business => 100,
                        ExpenseCategory.split => _businessUsePercent.clamp(
                          1,
                          99,
                        ),
                      };
                    });
                  },
                  onPercentChanged: (value) {
                    setState(() {
                      _businessUsePercent = value.round().clamp(1, 99);
                    });
                  },
                ),
              ],
              const SizedBox(height: 12),
              TextFormField(
                controller: _memoController,
                minLines: 1,
                maxLines: 3,
                decoration: _softInputDecoration(
                  labelText: _strings.note,
                  icon: Icons.notes_outlined,
                ),
              ),
              if (widget.existing != null) ...[
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () => Navigator.pop(
                    context,
                    _DeleteMaintenanceAction(widget.existing!.id),
                  ),
                  icon: const Icon(Icons.delete_outline),
                  label: Text(_strings.deleteAction),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _deepRed,
                    minimumSize: const Size.fromHeight(48),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickCar() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      backgroundColor: _luxuryBlack,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final car in widget.cars)
              ListTile(
                title: Text(car.displayName, style: TextStyle(color: _ink)),
                onTap: () => Navigator.pop(context, car.id),
              ),
          ],
        ),
      ),
    );
    if (picked == null) {
      return;
    }
    setState(() => _carId = picked);
  }

  Future<void> _pickDate(bool end) async {
    final initial = end ? (_endDate ?? _startDate) : _startDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1970),
      lastDate: DateTime(2100),
    );
    if (picked == null) {
      return;
    }
    setState(() {
      if (end) {
        _endDate = picked;
      } else {
        _startDate = picked;
      }
    });
  }

  void _save() {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    final amount = _amount;
    if (amount == null) {
      return;
    }
    final keptCategory = widget.proUnlocked
        ? _expenseCategory
        : widget.existing?.expenseCategory ?? ExpenseCategory.personal;
    final keptPercent = widget.proUnlocked
        ? _effectivePercent
        : widget.existing?.businessUsePercent ?? 0;
    Navigator.pop(
      context,
      MaintenanceCost(
        id: widget.existing?.id ?? _createLocalId('cost'),
        carId: _carId,
        kind: _kind,
        amountYen: amount,
        startDate: DateTime(_startDate.year, _startDate.month, _startDate.day),
        endDate: _recurrence == CostRecurrence.once || _endDate == null
            ? null
            : DateTime(_endDate!.year, _endDate!.month, _endDate!.day),
        recurrence: _recurrence,
        memo: _memoController.text.trim(),
        expenseCategory: keptCategory,
        businessUsePercent: keptPercent,
      ),
    );
  }
}

class _CostItemsPage extends StatefulWidget {
  const _CostItemsPage({
    required this.title,
    required this.subtitle,
    required this.fuel,
    required this.costs,
    required this.period,
    required this.now,
    required this.carName,
    this.onEditFuel,
    this.onEditCost,
  });

  final String title;
  final String subtitle;
  final List<FuelRecord> fuel;
  final List<MaintenanceCost> costs;
  final SpendPeriod period;
  final DateTime now;
  final String Function(String carId) carName;
  final Future<Object?> Function(FuelRecord record)? onEditFuel;
  final Future<Object?> Function(MaintenanceCost cost)? onEditCost;

  @override
  State<_CostItemsPage> createState() => _CostItemsPageState();
}

class _CostItemsPageState extends State<_CostItemsPage> {
  late final List<FuelRecord> _fuel = List.of(widget.fuel);
  late final List<MaintenanceCost> _costs = List.of(widget.costs);

  @override
  Widget build(BuildContext context) {
    final fuelTotal = _fuel.fold<int>(
      0,
      (sum, record) => sum + record.amountYen,
    );
    final runningTotal = _costs.fold<int>(
      0,
      (sum, cost) =>
          sum + maintenanceAmountInPeriod(cost, widget.period, widget.now),
    );
    return Scaffold(
      backgroundColor: _luxuryBlack,
      appBar: AppBar(
        backgroundColor: _luxuryBlack,
        title: Text(
          widget.title,
          style: TextStyle(color: _ink, fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            Text(widget.subtitle, style: TextStyle(color: _muted)),
            const SizedBox(height: 12),
            Text(
              _formatYen(fuelTotal + runningTotal),
              style: TextStyle(
                color: _ink,
                fontSize: 28,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${_strings.fuelCost} ${_formatYen(fuelTotal)} · ${_strings.maintenance} ${_formatYen(runningTotal)}',
              style: TextStyle(color: _muted, fontSize: 12),
            ),
            const SizedBox(height: 18),
            if (_fuel.isEmpty && _costs.isEmpty)
              Text(
                _strings.noRecordsInPeriod(widget.subtitle),
                style: TextStyle(color: _muted, height: 1.4),
              ),
            for (final record in _fuel) ...[
              _CategoryFillTile(
                record: record,
                onTap: widget.onEditFuel == null
                    ? null
                    : () async {
                        final result = await widget.onEditFuel!(record);
                        if (!mounted || result == null) return;
                        setState(() {
                          final index = _fuel.indexOf(record);
                          if (index < 0) return;
                          if (result is FuelRecord) {
                            _fuel[index] = result;
                          } else if (result is _DeleteRecordAction) {
                            _fuel.removeAt(index);
                          }
                        });
                      },
              ),
              const SizedBox(height: 10),
            ],
            for (final cost in _costs) ...[
              _MaintenanceItemTile(
                cost: cost,
                period: widget.period,
                now: widget.now,
                carName: widget.carName(cost.carId),
                onTap: widget.onEditCost == null
                    ? null
                    : () async {
                        final result = await widget.onEditCost!(cost);
                        if (!mounted || result == null) return;
                        setState(() {
                          final index = _costs.indexWhere(
                            (item) => item.id == cost.id,
                          );
                          if (result is _DeleteMaintenanceAction) {
                            _costs.removeWhere((item) => item.id == result.id);
                          } else if (result is MaintenanceCost && index >= 0) {
                            _costs[index] = result;
                          }
                        });
                      },
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}

class _HomeRecordDock extends StatelessWidget {
  const _HomeRecordDock({
    required this.showHint,
    required this.onHintTap,
    required this.onRecordTap,
  });

  final bool showHint;
  final VoidCallback onHintTap;
  final VoidCallback onRecordTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 22, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          AnimatedSize(
            alignment: Alignment.bottomRight,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            child: showHint
                ? Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _RecordHintBubble(visible: true, onTap: onHintTap),
                  )
                : const SizedBox(width: 0, height: 0),
          ),
          _RecordActionButton(onTap: onRecordTap),
        ],
      ),
    );
  }
}

class _RecordHintBubble extends StatelessWidget {
  const _RecordHintBubble({required this.visible, required this.onTap});

  final bool visible;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      ignoring: !visible,
      child: AnimatedSlide(
        offset: visible ? Offset.zero : const Offset(0, 0.18),
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
        child: AnimatedOpacity(
          opacity: visible ? 1 : 0,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          child: AnimatedScale(
            scale: visible ? 1 : 0.96,
            duration: const Duration(milliseconds: 420),
            curve: Curves.easeOutBack,
            child: GestureDetector(
              onTap: onTap,
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
                decoration: BoxDecoration(
                  color: _panelSoft.withValues(alpha: 0.96),
                  borderRadius: BorderRadius.circular(_radiusPill),
                  border: Border.all(
                    color: _blue.withValues(alpha: 0.72),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _shadowColor(0.22),
                      blurRadius: 18,
                      offset: const Offset(0, 10),
                    ),
                    BoxShadow(
                      color: _blue.withValues(alpha: 0.14),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _strings.newRecordHint,
                      style: TextStyle(
                        color: _ink,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(width: 6),
                    Icon(Icons.keyboard_arrow_down_rounded, color: _blue),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RecordActionButton extends StatelessWidget {
  const _RecordActionButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: _strings.recordFuel,
      child: _PressableScale(
        onTap: onTap,
        haptic: _TapHaptic.medium,
        pressedScale: 0.92,
        child: Container(
          width: 62,
          height: 62,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(31),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: _recordButtonGradientColors,
            ),
            border: Border.all(color: _recordButtonBorderColor, width: 1.8),
            boxShadow: [
              BoxShadow(
                color: _shadowColor(_isLightMode ? 0.20 : 0.46),
                blurRadius: 20,
                offset: const Offset(0, 12),
              ),
              BoxShadow(
                color: _blue.withValues(alpha: 0.34),
                blurRadius: 22,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Icon(Icons.local_gas_station, color: _onAccent, size: 30),
        ),
      ),
    );
  }
}

class _StaggeredSlideFade extends StatefulWidget {
  const _StaggeredSlideFade({
    super.key,
    required this.index,
    required this.direction,
    required this.child,
  });

  final int index;
  final int direction;
  final Widget child;

  @override
  State<_StaggeredSlideFade> createState() => _StaggeredSlideFadeState();
}

class _StaggeredSlideFadeState extends State<_StaggeredSlideFade>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Animation<double> _curve;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 340 + widget.index.clamp(0, 4) * 18),
    );
    _curve = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOutCubicEmphasized,
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final normalizedDirection = widget.direction >= 0 ? 1.0 : -1.0;
    return FadeTransition(
      opacity: _curve,
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.996, end: 1).animate(_curve),
        child: SlideTransition(
          position: Tween<Offset>(
            begin: Offset(0.014 * normalizedDirection, 0.006),
            end: Offset.zero,
          ).animate(_curve),
          child: widget.child,
        ),
      ),
    );
  }
}

class _EmptyHome extends StatelessWidget {
  const _EmptyHome();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(_space28),
        child: Text(
          _strings.firstFuelRecordPrompt,
          textAlign: TextAlign.center,
          style: TextStyle(color: _muted, fontSize: 16),
        ),
      ),
    );
  }
}

class _SettingsResult {
  const _SettingsResult({
    required this.cars,
    required this.records,
    required this.maintenance,
    required this.proUnlocked,
    required this.themePreference,
    required this.languagePreference,
    required this.unitPreference,
  });

  final List<CarProfile> cars;
  final List<FuelRecord> records;
  final List<MaintenanceCost> maintenance;
  final bool proUnlocked;
  final AppThemePreference themePreference;
  final AppLanguagePreference languagePreference;
  final AppUnitPreference unitPreference;
}

class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
    required this.cars,
    required this.records,
    required this.maintenance,
    required this.proUnlocked,
    required this.themePreference,
    required this.languagePreference,
    required this.unitPreference,
    required this.onThemePreferenceChanged,
    required this.onLanguagePreferenceChanged,
    required this.onUnitPreferenceChanged,
  });

  final List<CarProfile> cars;
  final List<FuelRecord> records;
  final List<MaintenanceCost> maintenance;
  final bool proUnlocked;
  final AppThemePreference themePreference;
  final AppLanguagePreference languagePreference;
  final AppUnitPreference unitPreference;
  final ValueChanged<AppThemePreference> onThemePreferenceChanged;
  final ValueChanged<AppLanguagePreference> onLanguagePreferenceChanged;
  final ValueChanged<AppUnitPreference> onUnitPreferenceChanged;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final List<CarProfile> _cars = List<CarProfile>.of(widget.cars);
  late final List<FuelRecord> _records = List<FuelRecord>.of(widget.records);
  late final List<MaintenanceCost> _maintenance = List<MaintenanceCost>.of(
    widget.maintenance,
  );
  late bool _proUnlocked = widget.proUnlocked;
  late AppThemePreference _themePreference = widget.themePreference;
  late AppLanguagePreference _languagePreference = widget.languagePreference;
  late AppUnitPreference _unitPreference = widget.unitPreference;
  final InAppPurchase _inAppPurchase = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _purchaseSubscription;
  ProductDetails? _proProduct;
  bool _storeAvailable = false;
  bool _isPurchasePending = false;
  String? _storeMessage;

  @override
  void initState() {
    super.initState();
    _purchaseSubscription = _inAppPurchase.purchaseStream.listen(
      _handlePurchaseUpdates,
      onError: (_) {
        if (!mounted) {
          return;
        }
        setState(() {
          _isPurchasePending = false;
          _storeMessage = _strings.storeStatusFailed;
        });
      },
    );
    unawaited(_loadProductDetails());
  }

  @override
  void dispose() {
    _purchaseSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          return;
        }
        _close();
      },
      child: Scaffold(
        backgroundColor: _luxuryBlack,
        appBar: AppBar(
          backgroundColor: _luxuryBlack,
          surfaceTintColor: _luxuryBlack,
          title: Text(
            _strings.settings,
            style: TextStyle(color: _ink, fontWeight: FontWeight.w800),
          ),
          leading: IconButton(onPressed: _close, icon: Icon(Icons.arrow_back)),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              _screenPadding,
              _tileGap,
              _screenPadding,
              _space28,
            ),
            children: [
              _SettingsSectionTitle(_strings.vehicles),
              for (final car in _cars)
                _SettingsTile(
                  icon: Icons.directions_car_outlined,
                  title: car.name,
                  subtitle: _carSettingsSubtitle(car),
                  trailing: Icons.more_horiz,
                  onTap: () => _editCar(car),
                ),
              _SettingsTile(
                icon: Icons.add,
                title: !_proUnlocked && _cars.length >= 3
                    ? _strings.addFourthVehicle
                    : _strings.addVehicle,
                subtitle: !_proUnlocked && _cars.length >= 3
                    ? _strings.unlockVehicleLimit
                    : _strings.freeThreeVehicles,
                trailing: !_proUnlocked && _cars.length >= 3
                    ? Icons.lock_outline
                    : Icons.chevron_right,
                onTap: !_proUnlocked && _cars.length >= 3
                    ? _showProSheet
                    : _addCar,
              ),
              const SizedBox(height: _sectionGap),
              _SettingsSectionTitle(_strings.display),
              _SettingsTile(
                icon: Icons.brightness_6_outlined,
                title: _strings.displayMode,
                subtitle: _themePreference.label,
                trailing: Icons.chevron_right,
                onTap: _showThemePreferenceSheet,
              ),
              _SettingsTile(
                icon: Icons.language_outlined,
                title: _strings.language,
                subtitle: _languagePreference.label,
                trailing: Icons.chevron_right,
                onTap: _showLanguagePreferenceSheet,
              ),
              _SettingsTile(
                icon: Icons.straighten_outlined,
                title: _strings.units,
                subtitle: _unitPreference.label,
                trailing: Icons.chevron_right,
                onTap: _showUnitPreferenceSheet,
              ),
              const SizedBox(height: _sectionGap),
              const _SettingsSectionTitle('Pro'),
              _ProPanel(isUnlocked: _proUnlocked, onTap: _showProSheet),
              const SizedBox(height: _sectionGap),
              _SettingsSectionTitle(_strings.taxFiling),
              _SettingsTile(
                icon: Icons.work_outline,
                title: _strings.expenseCategory,
                subtitle: _proUnlocked
                    ? _strings.expenseCategoryEnabled
                    : _strings.expenseCategoryLocked,
                trailing: _proUnlocked
                    ? Icons.chevron_right
                    : Icons.lock_outline,
                locked: !_proUnlocked,
                onTap: _proUnlocked ? _showExpenseGuide : _showProSheet,
              ),
              _SettingsTile(
                icon: Icons.file_download_outlined,
                title: _strings.csvExport,
                subtitle: _proUnlocked
                    ? _strings.csvExportReady
                    : _strings.csvExportLocked,
                trailing: _proUnlocked
                    ? Icons.file_download_outlined
                    : Icons.lock_outline,
                locked: !_proUnlocked,
                onTap: _proUnlocked ? _exportCsv : _showProSheet,
              ),
              _SettingsTile(
                icon: Icons.picture_as_pdf_outlined,
                title: _strings.pdfReport,
                subtitle: _proUnlocked
                    ? _strings.pdfReportReady
                    : _strings.pdfReportLocked,
                trailing: _proUnlocked
                    ? Icons.chevron_right
                    : Icons.lock_outline,
                locked: !_proUnlocked,
                onTap: _proUnlocked ? _exportPdfReport : _showProSheet,
              ),
              _SettingsTile(
                icon: Icons.receipt_long_outlined,
                title: _strings.receiptList,
                subtitle: _proUnlocked
                    ? _strings.receiptListReady
                    : _strings.receiptListLocked,
                trailing: _proUnlocked
                    ? Icons.chevron_right
                    : Icons.lock_outline,
                locked: !_proUnlocked,
                onTap: _proUnlocked ? _showReceiptListPage : _showProSheet,
              ),
              const SizedBox(height: _sectionGap),
              _SettingsSectionTitle(_strings.data),
              _SettingsTile(
                icon: Icons.archive_outlined,
                title: _strings.exportBackup,
                subtitle: _strings.exportBackupSubtitle,
                trailing: Icons.ios_share,
                onTap: _exportBackup,
              ),
              _SettingsTile(
                icon: Icons.restore_outlined,
                title: _strings.importBackup,
                subtitle: _strings.importBackupSubtitle,
                trailing: Icons.chevron_right,
                onTap: _confirmImportBackup,
              ),
              _SettingsTile(
                icon: Icons.cloud_outlined,
                title: _strings.iCloudSetupGuide,
                subtitle: _strings.iCloudSetupSubtitle,
                trailing: Icons.info_outline,
                onTap: _showICloudBackupInfo,
              ),
              _SettingsTile(
                icon: Icons.privacy_tip_outlined,
                title: _strings.privacy,
                subtitle: _strings.privacySubtitle,
                trailing: Icons.chevron_right,
                onTap: _showPrivacyInfo,
              ),
              if (kDebugMode) ...[
                const SizedBox(height: _sectionGap),
                _SettingsSectionTitle(_strings.debug),
                _SettingsTile(
                  icon: Icons.science_outlined,
                  title: _strings.loadSampleData,
                  subtitle: _strings.loadSampleDataSubtitle,
                  trailing: Icons.refresh,
                  onTap: _confirmLoadSampleData,
                ),
                _SettingsTile(
                  icon: Icons.delete_sweep_outlined,
                  title: _strings.resetAllData,
                  subtitle: _strings.resetAllDataSubtitle,
                  trailing: Icons.chevron_right,
                  onTap: _confirmResetAllData,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  _SettingsResult _result() {
    return _SettingsResult(
      cars: List<CarProfile>.of(_cars),
      records: List<FuelRecord>.of(_records),
      maintenance: List<MaintenanceCost>.of(_maintenance),
      proUnlocked: _proUnlocked,
      themePreference: _themePreference,
      languagePreference: _languagePreference,
      unitPreference: _unitPreference,
    );
  }

  void _close() {
    Navigator.pop(context, _result());
  }

  Future<void> _persistSettingsState() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _carsKey,
      jsonEncode(_cars.map((car) => car.toJson()).toList()),
    );
    await prefs.setString(
      _recordsKey,
      jsonEncode(_records.map((record) => record.toJson()).toList()),
    );
    await prefs.setString(
      _maintenanceKey,
      jsonEncode(_maintenance.map((cost) => cost.toJson()).toList()),
    );
    await prefs.setBool(_proUnlockedKey, _proUnlocked);
  }

  String _carSettingsSubtitle(CarProfile car) {
    final modelText = car.model.isEmpty ? _strings.noModel : car.model;
    if (_proUnlocked) {
      return modelText;
    }
    return '$modelText ・ ${_strings.freeSlot(_cars.indexOf(car) + 1)}';
  }

  Future<void> _showThemePreferenceSheet() async {
    final picked = await showModalBottomSheet<AppThemePreference>(
      context: context,
      showDragHandle: true,
      backgroundColor: _luxuryBlack,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            _screenPadding,
            _space4,
            _screenPadding,
            _space20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _strings.displayMode,
                style: TextStyle(
                  color: _ink,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: _space12),
              for (final preference in AppThemePreference.values)
                _PickerOption(
                  label: preference.label,
                  subtitle: preference.subtitle,
                  selected: preference == _themePreference,
                  onTap: () => Navigator.pop(context, preference),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked == null) {
      return;
    }
    setState(() => _themePreference = picked);
    widget.onThemePreferenceChanged(picked);
  }

  Future<void> _showLanguagePreferenceSheet() async {
    final picked = await showModalBottomSheet<AppLanguagePreference>(
      context: context,
      showDragHandle: true,
      backgroundColor: _luxuryBlack,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            _screenPadding,
            _space4,
            _screenPadding,
            _space20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _strings.selectLanguage,
                style: TextStyle(
                  color: _ink,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: _space12),
              for (final preference in AppLanguagePreference.values)
                _PickerOption(
                  label: preference.label,
                  subtitle: preference.subtitle,
                  selected: preference == _languagePreference,
                  onTap: () => Navigator.pop(context, preference),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked == null) {
      return;
    }
    setState(() => _languagePreference = picked);
    widget.onLanguagePreferenceChanged(picked);
  }

  Future<void> _showUnitPreferenceSheet() async {
    final picked = await showModalBottomSheet<AppUnitPreference>(
      context: context,
      showDragHandle: true,
      backgroundColor: _luxuryBlack,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            _screenPadding,
            _space4,
            _screenPadding,
            _space20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _strings.selectUnits,
                style: TextStyle(
                  color: _ink,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: _space12),
              for (final preference in AppUnitPreference.values)
                _PickerOption(
                  label: preference.label,
                  subtitle: preference.subtitle,
                  selected: preference == _unitPreference,
                  onTap: () => Navigator.pop(context, preference),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked == null) {
      return;
    }
    setState(() => _unitPreference = picked);
    widget.onUnitPreferenceChanged(picked);
  }

  Future<void> _addCar() async {
    final car = await showModalBottomSheet<CarProfile>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: _luxuryBlack,
      builder: (context) => _CarEditorSheet(
        title: _strings.addVehicle,
        actionLabel: _strings.add,
        existingCars: _cars,
      ),
    );
    if (car == null) {
      return;
    }
    setState(() => _cars.add(car));
    await _persistSettingsState();
  }

  Future<void> _editCar(CarProfile car) async {
    final result = await showModalBottomSheet<Object>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: _luxuryBlack,
      builder: (context) => _CarEditorSheet(
        title: _strings.editVehicle,
        actionLabel: _strings.saveAction,
        initialCar: car,
        existingCars: _cars,
        allowDelete: _cars.length > 1,
        relatedRecordCount: _records.where(car.matchesRecord).length,
      ),
    );
    if (result == null) {
      return;
    }
    setState(() {
      if (result is CarProfile) {
        final index = _cars.indexOf(car);
        if (index >= 0) {
          _cars[index] = result;
          for (
            var recordIndex = 0;
            recordIndex < _records.length;
            recordIndex += 1
          ) {
            if (_records[recordIndex].carId == result.id) {
              _records[recordIndex] = _records[recordIndex].copyWith(
                carName: result.displayName,
              );
            }
          }
        }
      } else if (result is _DeleteCarAction) {
        _records.removeWhere(car.matchesRecord);
        _maintenance.removeWhere((cost) => cost.carId == car.id);
        _cars.remove(car);
      }
    });
    await _persistSettingsState();
  }

  void _showProSheet() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: _luxuryBlack,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            _screenPadding,
            _space4,
            _screenPadding,
            _space24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _strings.proTitle,
                style: TextStyle(
                  color: _ink,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: _space8),
              Text(_strings.proPitch, style: TextStyle(color: _muted)),
              const SizedBox(height: _space16),
              _ProFeature(text: _strings.proFeatureExpense),
              _ProFeature(text: _strings.proFeatureExports),
              _ProFeature(text: _strings.proFeatureReceipts),
              _ProFeature(text: _strings.proFeatureVehicles),
              const SizedBox(height: _tileGap),
              _PurchaseInfoCard(
                priceLabel: _proProduct?.price ?? _strings.loadingPrice,
                statusLabel: _proUnlocked
                    ? _strings.proActiveOnDevice
                    : _storeMessage ??
                          (_storeAvailable
                              ? _strings.appStoreAvailable
                              : _strings.appStoreConnecting),
              ),
              const SizedBox(height: _space16),
              FilledButton(
                onPressed: _proUnlocked || _isPurchasePending ? null : _buyPro,
                style: FilledButton.styleFrom(
                  backgroundColor: _blue,
                  foregroundColor: _onAccent,
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(_radiusSm),
                  ),
                ),
                child: Text(
                  _proUnlocked
                      ? _strings.proActive
                      : _isPurchasePending
                      ? _strings.processing
                      : _strings.buyPro,
                ),
              ),
              const SizedBox(height: _tileGap),
              TextButton(
                onPressed: _isPurchasePending ? null : _restorePurchases,
                style: TextButton.styleFrom(
                  foregroundColor: _blue,
                  minimumSize: const Size.fromHeight(44),
                ),
                child: Text(
                  _strings.restorePurchase,
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _loadProductDetails() async {
    final available = await _inAppPurchase.isAvailable();
    if (!mounted) {
      return;
    }
    if (!available) {
      setState(() {
        _storeAvailable = false;
        _storeMessage = _strings.appStoreUnavailable;
      });
      return;
    }

    final response = await _inAppPurchase.queryProductDetails({_proProductId});
    if (!mounted) {
      return;
    }
    if (response.error != null) {
      setState(() {
        _storeAvailable = true;
        _storeMessage = response.error!.message;
      });
      return;
    }
    if (response.productDetails.isEmpty) {
      setState(() {
        _storeAvailable = true;
        _storeMessage = _strings.proProductUnset;
      });
      return;
    }
    setState(() {
      _storeAvailable = true;
      _proProduct = response.productDetails.first;
      _storeMessage = null;
    });
  }

  Future<void> _buyPro() async {
    if (_proUnlocked) {
      return;
    }
    if (_proProduct == null) {
      await _loadProductDetails();
    }
    if (!mounted) {
      return;
    }
    final product = _proProduct;
    if (product == null) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_storeMessage ?? _strings.proProductUnavailable),
        ),
      );
      return;
    }
    setState(() => _isPurchasePending = true);
    try {
      await _inAppPurchase.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: product),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _isPurchasePending = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_strings.purchaseStartFailed(error))),
      );
    }
  }

  Future<void> _restorePurchases() async {
    setState(() => _isPurchasePending = true);
    try {
      await _inAppPurchase.restorePurchases();
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_strings.restoringPurchases)));
      unawaited(
        Future<void>.delayed(const Duration(seconds: 5), () {
          if (!mounted || !_isPurchasePending || _proUnlocked) {
            return;
          }
          setState(() => _isPurchasePending = false);
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(_strings.noPurchasesFound)));
        }),
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() => _isPurchasePending = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_strings.restoreFailed(error))));
    }
  }

  Future<void> _handlePurchaseUpdates(
    List<PurchaseDetails> purchaseDetailsList,
  ) async {
    for (final purchase in purchaseDetailsList) {
      if (purchase.productID != _proProductId) {
        continue;
      }
      switch (purchase.status) {
        case PurchaseStatus.pending:
          if (mounted) {
            setState(() => _isPurchasePending = true);
          }
          break;
        case PurchaseStatus.error:
          if (mounted) {
            setState(() {
              _isPurchasePending = false;
              _storeMessage =
                  purchase.error?.message ?? _strings.purchaseFailed;
            });
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(_storeMessage ?? _strings.purchaseFailed)),
            );
          }
          break;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          if (mounted) {
            setState(() {
              _proUnlocked = true;
              _isPurchasePending = false;
              _storeMessage = null;
            });
            await _persistSettingsState();
            if (!mounted) {
              break;
            }
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: Text(_strings.proActivated)));
          }
          break;
        case PurchaseStatus.canceled:
          if (mounted) {
            setState(() => _isPurchasePending = false);
          }
          break;
      }
      if (purchase.pendingCompletePurchase) {
        await _inAppPurchase.completePurchase(purchase);
      }
    }
  }

  Future<void> _exportBackup() async {
    try {
      final documents = await _appDocumentsDirectory();
      final backupsDir = Directory(p.join(documents.path, 'backups'));
      await backupsDir.create(recursive: true);
      final timestamp = DateTime.now();
      final file = File(
        p.join(
          backupsDir.path,
          'kyuuyu_cho_backup_${timestamp.millisecondsSinceEpoch}.json',
        ),
      );
      final payload = await _backupPayload(exportedAt: timestamp);
      await file.writeAsString(
        const JsonEncoder.withIndent('  ').convert(payload),
        flush: true,
      );
      if (!mounted) {
        return;
      }
      await _presentFileActionSheet(
        context: context,
        path: file.path,
        fallbackMessage: _strings.backupExported,
      );
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_strings.backupFailed(error))));
    }
  }

  Future<Map<String, Object?>> _backupPayload({
    required DateTime exportedAt,
  }) async {
    final media = <Map<String, Object?>>[];
    final seenPaths = <String>{};

    Future<void> addMedia(String? storedPath) async {
      final relativePath = _relativeStoredFilePath(storedPath);
      if (relativePath == null ||
          relativePath.isEmpty ||
          !seenPaths.add(relativePath)) {
        return;
      }
      final resolvedPath = _resolveStoredFilePath(relativePath);
      if (resolvedPath == null) {
        return;
      }
      final file = File(resolvedPath);
      if (!await file.exists()) {
        return;
      }
      media.add({
        'path': relativePath,
        'data': base64Encode(await file.readAsBytes()),
      });
    }

    for (final car in _cars) {
      await addMedia(car.photoPath);
    }
    for (final record in _records) {
      await addMedia(record.receiptPath);
    }

    return {
      'version': _backupVersion,
      'exportedAt': exportedAt.toIso8601String(),
      'app': _strings.appTitle,
      'cars': _cars.map((car) => car.toJson()).toList(),
      'records': _records.map((record) => record.toJson()).toList(),
      'maintenance': _maintenance.map((cost) => cost.toJson()).toList(),
      'media': media,
    };
  }

  Future<void> _confirmImportBackup() async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      backgroundColor: _luxuryBlack,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            _screenPadding,
            _space4,
            _screenPadding,
            _space24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _strings.importBackup,
                style: TextStyle(
                  color: _ink,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: _space8),
              Text(
                _strings.importBackupMessage,
                style: TextStyle(color: _muted, height: 1.45),
              ),
              const SizedBox(height: _space16),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                style: FilledButton.styleFrom(
                  backgroundColor: _blue,
                  foregroundColor: _onAccent,
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(_radiusSm),
                  ),
                ),
                child: Text(_strings.chooseRestoreFile),
              ),
              const SizedBox(height: _space8),
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                style: TextButton.styleFrom(
                  foregroundColor: _muted,
                  minimumSize: const Size.fromHeight(44),
                ),
                child: Text(_strings.cancel),
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed != true) {
      return;
    }
    await _importBackup();
  }

  Future<void> _importBackup() async {
    try {
      final path = await PdfReportService.pickBackupFile();
      if (path == null || path.isEmpty) {
        return;
      }
      final decoded = jsonDecode(await File(path).readAsString());
      if (decoded is! Map) {
        throw FormatException(_strings.invalidBackupFormat);
      }
      final payload = Map<String, Object?>.from(decoded);
      final version = payload['version'];
      if (version is! num || version.toInt() > _backupVersion) {
        throw FormatException(_strings.unsupportedBackupVersion);
      }
      final cars = (payload['cars'] as List<dynamic>? ?? [])
          .whereType<Map>()
          .map((item) => CarProfile.fromJson(Map<String, Object?>.from(item)))
          .where((car) => car.name.isNotEmpty)
          .toList();
      final records =
          (payload['records'] as List<dynamic>? ?? [])
              .whereType<Map>()
              .map(
                (item) => FuelRecord.fromJson(Map<String, Object?>.from(item)),
              )
              .where((record) => record.carName.isNotEmpty)
              .toList()
            ..sort((a, b) => b.date.compareTo(a.date));
      final maintenance = maintenanceCostsFromJsonList(payload['maintenance']);
      if (cars.isEmpty) {
        throw FormatException(_strings.backupMissingVehicles);
      }

      await _restoreBackupMedia(payload['media']);
      setState(() {
        _cars
          ..clear()
          ..addAll(cars);
        _records
          ..clear()
          ..addAll(records);
        _maintenance
          ..clear()
          ..addAll(maintenance);
      });
      await _persistSettingsState();
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_strings.backupRestored)));
    } catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_strings.restoreBackupFailed(error))),
      );
    }
  }

  Future<void> _restoreBackupMedia(Object? mediaValue) async {
    if (mediaValue is! List) {
      return;
    }
    final documents = await _appDocumentsDirectory();
    for (final item in mediaValue.whereType<Map>()) {
      final pathValue = item['path'] as String?;
      final dataValue = item['data'] as String?;
      if (pathValue == null ||
          dataValue == null ||
          pathValue.isEmpty ||
          p.isAbsolute(pathValue)) {
        continue;
      }
      final normalizedPath = p.normalize(pathValue);
      if (normalizedPath.startsWith('..')) {
        continue;
      }
      final bytes = base64Decode(dataValue);
      final target = File(p.join(documents.path, normalizedPath));
      await target.parent.create(recursive: true);
      await target.writeAsBytes(bytes, flush: true);
    }
  }

  Future<void> _confirmLoadSampleData() async {
    final confirmed = await _showDangerConfirmSheet(
      title: _strings.loadSampleData,
      message: _strings.loadSampleDataMessage,
      actionLabel: _strings.loadAction,
      destructive: false,
    );
    if (confirmed != true) {
      return;
    }
    setState(() {
      _cars
        ..clear()
        ..addAll(_sampleCars);
      _records
        ..clear()
        ..addAll(_sampleFuelRecords(DateTime.now()));
      _maintenance
        ..clear()
        ..addAll(_sampleMaintenanceCosts(DateTime.now()));
      _proUnlocked = true;
    });
    await _persistSettingsState();
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(_strings.sampleDataLoaded)));
  }

  Future<void> _confirmResetAllData() async {
    final confirmed = await _showDangerConfirmSheet(
      title: _strings.resetAllData,
      message: _strings.resetAllDataMessage,
      actionLabel: _strings.resetAction,
      destructive: true,
    );
    if (confirmed != true) {
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_carsKey);
    await prefs.remove(_recordsKey);
    await prefs.remove(_maintenanceKey);
    await prefs.remove(_selectedCarKey);
    await prefs.remove(_setupCompleteKey);
    await prefs.remove(_proUnlockedKey);
    setState(() {
      _cars
        ..clear()
        ..addAll(_sampleCars);
      _records
        ..clear()
        ..addAll(_sampleFuelRecords(DateTime.now()));
      _maintenance
        ..clear()
        ..addAll(_sampleMaintenanceCosts(DateTime.now()));
      _proUnlocked = false;
    });
    await _persistSettingsState();
    if (!mounted) {
      return;
    }
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(_strings.resetDone)));
  }

  Future<bool?> _showDangerConfirmSheet({
    required String title,
    required String message,
    required String actionLabel,
    required bool destructive,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      backgroundColor: _luxuryBlack,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            _screenPadding,
            _space4,
            _screenPadding,
            _space24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: _ink,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: _space8),
              Text(message, style: TextStyle(color: _muted, height: 1.45)),
              const SizedBox(height: _space16),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                style: FilledButton.styleFrom(
                  backgroundColor: destructive ? _deepRed : _blue,
                  foregroundColor: destructive ? _ink : _onAccent,
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(_radiusSm),
                  ),
                ),
                child: Text(actionLabel),
              ),
              const SizedBox(height: _space8),
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                style: TextButton.styleFrom(
                  foregroundColor: _muted,
                  minimumSize: const Size.fromHeight(44),
                ),
                child: Text(_strings.cancel),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _exportCsv() async {
    final rows = <List<dynamic>>[
      [
        'date',
        'car_id',
        'car',
        'car_model',
        'odometer_km',
        'liters',
        'amount_yen',
        'expense_category',
        'business_use_percent',
        'deductible_amount_yen',
        'full_tank',
        'receipt',
        'memo',
      ],
      for (final record in _records)
        [
          '${record.date.year}-${record.date.month.toString().padLeft(2, '0')}-${record.date.day.toString().padLeft(2, '0')}',
          _carForRecord(record)?.id ?? record.carId ?? '',
          _carForRecord(record)?.name ?? record.carName,
          _carForRecord(record)?.model ?? '',
          record.odometerKm,
          record.liters,
          record.amountYen,
          record.expenseCategory.csvValue,
          record.businessUsePercent,
          record.deductibleAmountYen,
          record.isFullTank ? 'yes' : 'no',
          record.hasReceipt ? 'yes' : 'no',
          record.memo,
        ],
    ];
    final spends = categorySpendOf(_records);
    final totalAmount = _records.fold<int>(
      0,
      (sum, record) => sum + record.amountYen,
    );
    final totalDeductible = _records.fold<int>(
      0,
      (sum, record) => sum + record.deductibleAmountYen,
    );
    rows
      ..add(<dynamic>[])
      ..add(<dynamic>[
        'category_total',
        'category',
        'records',
        'amount_yen',
        'deductible_amount_yen',
      ]);
    for (final spend in spends) {
      rows.add(<dynamic>[
        'category_total',
        spend.category.csvValue,
        spend.count,
        spend.grossYen,
        spend.deductibleYen,
      ]);
    }
    rows.add(<dynamic>[
      'category_total',
      'all',
      _records.length,
      totalAmount,
      totalDeductible,
    ]);
    final reportNow = DateTime.now();
    rows
      ..add(<dynamic>[])
      ..addAll(maintenanceCsvRows(_maintenance, reportNow));
    final csv = const CsvEncoder(addBom: true).convert(rows);
    final documents = await _appDocumentsDirectory();
    final exportsDir = Directory(p.join(documents.path, 'exports'));
    await exportsDir.create(recursive: true);
    final file = File(
      p.join(
        exportsDir.path,
        'kyuuyu_cho_${DateTime.now().millisecondsSinceEpoch}.csv',
      ),
    );
    await file.writeAsString(csv, flush: true);
    if (!mounted) {
      return;
    }
    await _presentFileActionSheet(
      context: context,
      path: file.path,
      fallbackMessage: _strings.csvSaved,
    );
  }

  Future<void> _exportPdfReport() async {
    final year = DateTime.now().year;
    try {
      final path = await PdfReportService.saveAnnualReport(
        _annualReportPayload(year),
      );
      if (!mounted) {
        return;
      }
      await _presentFileActionSheet(
        context: context,
        path: path,
        fallbackMessage: _strings.pdfSaved,
      );
    } on PlatformException catch (error) {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message ?? _strings.pdfSaveFailed)),
      );
    }
  }

  CarProfile? _carForRecord(FuelRecord record) {
    final byId = _cars.where((car) => car.id == record.carId);
    if (byId.isNotEmpty) {
      return byId.first;
    }
    final byName = _cars.where((car) => car.name == record.carName);
    return byName.isEmpty ? null : byName.first;
  }

  Map<String, Object?> _annualReportPayload(int year) {
    final yearlyRecords =
        _records.where((record) => record.date.year == year).toList()
          ..sort((a, b) => a.date.compareTo(b.date));
    final totalAmount = yearlyRecords.fold<int>(
      0,
      (sum, record) => sum + record.amountYen,
    );
    final totalDeductible = yearlyRecords.fold<int>(
      0,
      (sum, record) => sum + record.deductibleAmountYen,
    );
    final totalLiters = yearlyRecords.fold<double>(
      0,
      (sum, record) => sum + record.liters,
    );
    return {
      'year': year,
      'generatedAt': DateTime.now().toIso8601String(),
      'locale': _intlLocaleName(),
      'labels': {
        'appName': _strings.appTitle,
        'annualFuelReport': _strings.annualFuelReport,
        'generated': _strings.generated,
        'annualSummary': _strings.annualSummary,
        'byVehicle': _strings.byVehicle,
        'byCategory': _strings.byCategory,
        'categoryShort': _strings.categoryShort,
        'maintenance': _strings.maintenance,
        'occurrences': _strings.recurrence,
        'fuelHistory': _strings.fuelHistory,
        'vehicle': _strings.vehicle,
        'records': _strings.recordCount,
        'totalCost': _strings.totalCost,
        'deductibleAmount': _strings.deductibleAmount,
        'date': _strings.date,
        'fuelAmount': _strings.fuelAmount,
        'totalVolume': _strings.totalVolume,
        'receipts': _strings.receipts,
        'vehicleCount': _strings.vehicleCount,
        'noData': _strings.noDataAvailable,
      },
      'totals': {
        'amountYen': totalAmount,
        'totalCost': _formatYen(totalAmount),
        'deductibleAmountYen': totalDeductible,
        'deductibleCost': _formatYen(totalDeductible),
        'liters': totalLiters,
        'totalVolume': _formatVolume(totalLiters),
        'recordCount': yearlyRecords.length,
        'receiptCount': yearlyRecords
            .where((record) => record.hasReceipt)
            .length,
      },
      'categories': [
        for (final spend in categorySpendOf(yearlyRecords))
          {
            'name': spend.category.label,
            'category': spend.category.csvValue,
            'recordCount': spend.count,
            'amountYen': spend.grossYen,
            'totalCost': _formatYen(spend.grossYen),
            'deductibleAmountYen': spend.deductibleYen,
            'deductibleCost': _formatYen(spend.deductibleYen),
          },
      ],
      'maintenance': [
        for (final cost in _maintenance)
          {
            'name': cost.kind.label,
            'carId': cost.carId,
            'recurrence': cost.recurrence.label,
            'occurrences': maintenanceOccurrencesInPeriod(
              cost,
              SpendPeriod.year,
              DateTime(year, 6, 1),
            ),
            'eachAmount': _formatYen(cost.amountYen),
            'periodAmount': _formatYen(
              maintenanceAmountInPeriod(
                cost,
                SpendPeriod.year,
                DateTime(year, 6, 1),
              ),
            ),
            'memo': cost.memo,
          },
      ],
      'cars': [
        for (final car in _cars)
          {
            'id': car.id,
            'name': car.name,
            'model': car.model,
            'amountYen': yearlyRecords
                .where(car.matchesRecord)
                .fold<int>(0, (sum, record) => sum + record.amountYen),
            'totalCost': _formatYen(
              yearlyRecords
                  .where(car.matchesRecord)
                  .fold<int>(0, (sum, record) => sum + record.amountYen),
            ),
            'recordCount': yearlyRecords.where(car.matchesRecord).length,
            'deductibleAmountYen': yearlyRecords
                .where(car.matchesRecord)
                .fold<int>(
                  0,
                  (sum, record) => sum + record.deductibleAmountYen,
                ),
            'deductibleCost': _formatYen(
              yearlyRecords
                  .where(car.matchesRecord)
                  .fold<int>(
                    0,
                    (sum, record) => sum + record.deductibleAmountYen,
                  ),
            ),
          },
      ],
      'records': [
        for (final record in yearlyRecords)
          {
            'date': _formatDateFull(record.date),
            'carId': _carForRecord(record)?.id ?? record.carId,
            'carName': _carForRecord(record)?.displayName ?? record.carName,
            'carModel': _carForRecord(record)?.model ?? '',
            'odometerKm': record.odometerKm,
            'liters': record.liters,
            'volume': _formatVolume(record.liters),
            'amountYen': record.amountYen,
            'totalCost': _formatYen(record.amountYen),
            'expenseCategory': record.expenseCategory.label,
            'categoryCost':
                '${record.expenseCategory.label} ${_formatYen(record.deductibleAmountYen)}',
            'businessUsePercent': record.businessUsePercent,
            'deductibleAmountYen': record.deductibleAmountYen,
            'deductibleCost': _formatYen(record.deductibleAmountYen),
            'hasReceipt': record.hasReceipt,
            'memo': record.memo,
          },
      ],
    };
  }

  void _showExpenseGuide() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: _luxuryBlack,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            _screenPadding,
            _space4,
            _screenPadding,
            _space24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _strings.expenseCategory,
                style: TextStyle(
                  color: _ink,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: _space8),
              Text(
                _strings.expenseGuideMessage,
                style: TextStyle(color: _muted, height: 1.45),
              ),
              const SizedBox(height: _space16),
              FilledButton(
                onPressed: () => Navigator.pop(context),
                style: FilledButton.styleFrom(
                  backgroundColor: _blue,
                  foregroundColor: _onAccent,
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(_radiusSm),
                  ),
                ),
                child: Text('OK'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showReceiptListPage() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => ReceiptListPage(
          records: _records,
          onEdit: (record) async {
            final index = _records.indexOf(record);
            if (index < 0) {
              return null;
            }
            final result = await showModalBottomSheet<Object>(
              context: context,
              showDragHandle: true,
              isScrollControlled: true,
              backgroundColor: _luxuryBlack,
              builder: (context) => _AddRecordSheet(
                cars: _cars,
                proUnlocked: _proUnlocked,
                initialRecord: _records[index],
                allowDelete: true,
              ),
            );
            if (result is FuelRecord) {
              setState(() {
                _records[index] = result;
                _records.sort((a, b) => b.date.compareTo(a.date));
              });
              await _persistSettingsState();
            } else if (result is _DeleteRecordAction) {
              setState(() => _records.removeAt(index));
              await _persistSettingsState();
            }
            return result;
          },
        ),
      ),
    );
  }

  void _showICloudBackupInfo() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: _luxuryBlack,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            _screenPadding,
            _space4,
            _screenPadding,
            _space24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _strings.iCloudSetupGuide,
                style: TextStyle(
                  color: _ink,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: _space8),
              Text(
                _strings.iCloudGuideMessage,
                style: TextStyle(color: _muted, height: 1.45),
              ),
              const SizedBox(height: _space16),
              for (final feature in _strings.iCloudGuideFeatures)
                _ProFeature(text: feature),
              const SizedBox(height: _tileGap),
              FilledButton(
                onPressed: () => Navigator.pop(context),
                style: FilledButton.styleFrom(
                  backgroundColor: _blue,
                  foregroundColor: _onAccent,
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(_radiusSm),
                  ),
                ),
                child: Text('OK'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showPrivacyInfo() {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: _luxuryBlack,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            _screenPadding,
            _space4,
            _screenPadding,
            _space24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _strings.privacy,
                style: TextStyle(
                  color: _ink,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: _space8),
              Text(
                _strings.privacyMessage,
                style: TextStyle(color: _muted, height: 1.45),
              ),
              const SizedBox(height: _space16),
              for (final feature in _strings.privacyFeatures)
                _ProFeature(text: feature),
              const SizedBox(height: _tileGap),
              FilledButton(
                onPressed: () => Navigator.pop(context),
                style: FilledButton.styleFrom(
                  backgroundColor: _blue,
                  foregroundColor: _onAccent,
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(_radiusSm),
                  ),
                ),
                child: Text('OK'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsSectionTitle extends StatelessWidget {
  const _SettingsSectionTitle(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: _tileGap),
      child: Text(
        label,
        style: TextStyle(
          color: _muted,
          fontSize: 13,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.trailing,
    required this.onTap,
    this.locked = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final IconData trailing;
  final VoidCallback onTap;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: _tileGap),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(_radiusSm),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: locked ? _panelSoft : _panel,
            borderRadius: BorderRadius.circular(_radiusSm),
            border: locked ? Border.all(color: _line) : null,
          ),
          child: Row(
            children: [
              Icon(icon, color: locked ? _muted : _blue),
              const SizedBox(width: _tileGap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: locked ? _ink : _ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: _space4),
                    Text(
                      subtitle,
                      style: TextStyle(color: _muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Icon(trailing, color: locked ? _muted : _muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProPanel extends StatelessWidget {
  const _ProPanel({required this.isUnlocked, required this.onTap});

  final bool isUnlocked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(_radiusSm),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: _surface,
          borderRadius: BorderRadius.circular(_radiusSm),
          border: Border.all(color: _goldAccent.withValues(alpha: 0.45)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isUnlocked ? _strings.proActive : _strings.pdfReport,
              style: TextStyle(
                color: _ink,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: _space8),
            Text(
              isUnlocked
                  ? _strings.csvExportReady
                  : '${_strings.expenseCategory}、${_strings.proFeatureExports}、${_strings.proFeatureReceipts}、${_strings.proFeatureVehicles}',
              style: TextStyle(color: _muted, height: 1.35),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProFeature extends StatelessWidget {
  const _ProFeature({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: _tileGap),
      child: Row(
        children: [
          Icon(Icons.check_circle, color: _blue, size: 18),
          const SizedBox(width: _space8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: _ink, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _PurchaseInfoCard extends StatelessWidget {
  const _PurchaseInfoCard({
    required this.priceLabel,
    required this.statusLabel,
  });

  final String priceLabel;
  final String statusLabel;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(_cardPadding),
      decoration: BoxDecoration(
        color: _panelSoft,
        borderRadius: BorderRadius.circular(_radiusSm),
        border: Border.all(color: _line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  _strings.proTitle,
                  style: TextStyle(color: _ink, fontWeight: FontWeight.w900),
                ),
              ),
              Text(
                priceLabel,
                style: TextStyle(
                  color: _blue,
                  fontWeight: FontWeight.w900,
                  fontFamily: _displayFont,
                ),
              ),
            ],
          ),
          const SizedBox(height: _space4),
          Text(
            statusLabel,
            style: TextStyle(color: _muted, fontSize: 13, height: 1.35),
          ),
        ],
      ),
    );
  }
}

class InitialSetupPage extends StatefulWidget {
  const InitialSetupPage({super.key, required this.onComplete});

  final ValueChanged<List<CarProfile>> onComplete;

  @override
  State<InitialSetupPage> createState() => _InitialSetupPageState();
}

class _InitialSetupPageState extends State<InitialSetupPage> {
  CarProfile? _car;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _luxuryBlack,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            _screenPadding,
            _space28,
            _screenPadding,
            _space28,
          ),
          children: [
            Text(
              'KYUYUCHO',
              style: TextStyle(
                color: _ink,
                fontFamily: _displayFont,
                fontSize: 22,
                fontWeight: FontWeight.w600,
                height: 1.05,
              ),
            ),
            const SizedBox(height: _tileGap),
            Text(
              _strings.setFirstVehicle,
              style: TextStyle(
                color: _ink,
                fontSize: 30,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: _space8),
            Text(
              _strings.firstVehicleHint,
              style: TextStyle(color: _muted, height: 1.4),
            ),
            const SizedBox(height: _space24),
            if (_car == null)
              _SettingsTile(
                icon: Icons.directions_car_outlined,
                title: _strings.addVehicle,
                subtitle: _strings.freeThreeVehicles,
                trailing: Icons.chevron_right,
                onTap: _editCar,
              )
            else
              _SettingsTile(
                icon: Icons.directions_car_outlined,
                title: _car!.name,
                subtitle: _car!.model.isEmpty ? _strings.noModel : _car!.model,
                trailing: Icons.more_horiz,
                onTap: _editCar,
              ),
            const SizedBox(height: _space24),
            FilledButton(
              onPressed: _car == null
                  ? null
                  : () => widget.onComplete(<CarProfile>[_car!]),
              style: FilledButton.styleFrom(
                backgroundColor: _blue,
                foregroundColor: _onAccent,
                disabledBackgroundColor: _line,
                minimumSize: const Size.fromHeight(54),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(_radiusSm),
                ),
              ),
              child: Text(_strings.startApp),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editCar() async {
    final result = await showModalBottomSheet<CarProfile>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: _luxuryBlack,
      builder: (context) => _CarEditorSheet(
        title: _car == null ? _strings.addVehicle : _strings.editVehicle,
        actionLabel: _car == null ? _strings.add : _strings.saveAction,
        initialCar: _car,
        existingCars: _car == null ? const [] : [_car!],
      ),
    );
    if (result == null) {
      return;
    }
    setState(() => _car = result);
  }
}

class _CarEditorSheet extends StatefulWidget {
  const _CarEditorSheet({
    required this.title,
    required this.actionLabel,
    this.existingCars = const [],
    this.initialCar,
    this.allowDelete = false,
    this.relatedRecordCount = 0,
  });

  final String title;
  final String actionLabel;
  final List<CarProfile> existingCars;
  final CarProfile? initialCar;
  final bool allowDelete;
  final int relatedRecordCount;

  @override
  State<_CarEditorSheet> createState() => _CarEditorSheetState();
}

class _CarEditorSheetState extends State<_CarEditorSheet> {
  final _nameController = TextEditingController();
  final _modelController = TextEditingController();
  String? _photoPath;

  @override
  void initState() {
    super.initState();
    _nameController.text = widget.initialCar?.name ?? '';
    _modelController.text = widget.initialCar?.model ?? '';
    _photoPath = widget.initialCar?.photoPath;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _modelController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          _screenPadding,
          _space4,
          _screenPadding,
          MediaQuery.of(context).viewInsets.bottom + _space24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.title,
              style: TextStyle(
                color: _ink,
                fontSize: 24,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: _space16),
            _VehiclePhotoField(photoPath: _photoPath, onTap: _pickVehiclePhoto),
            const SizedBox(height: _space12),
            TextField(
              controller: _nameController,
              autofocus: widget.initialCar == null,
              decoration: _softInputDecoration(
                labelText: _strings.vehicleName,
                icon: Icons.directions_car_outlined,
              ),
            ),
            const SizedBox(height: _tileGap),
            TextField(
              controller: _modelController,
              decoration: _softInputDecoration(
                labelText: _strings.vehicleModelGrade,
                icon: Icons.badge_outlined,
              ),
            ),
            const SizedBox(height: _space16),
            FilledButton(
              onPressed: _save,
              style: FilledButton.styleFrom(
                backgroundColor: _blue,
                foregroundColor: _onAccent,
                minimumSize: const Size.fromHeight(54),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(_radiusSm),
                ),
              ),
              child: Text(widget.actionLabel),
            ),
            if (widget.initialCar != null) ...[
              const SizedBox(height: _tileGap),
              OutlinedButton.icon(
                onPressed: widget.allowDelete ? _confirmDelete : null,
                icon: Icon(Icons.delete_outline),
                label: Text(_strings.deleteVehicle),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _deepRed,
                  disabledForegroundColor: _muted,
                  side: BorderSide(
                    color: widget.allowDelete ? _dangerLine : _line,
                  ),
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(_radiusSm),
                  ),
                ),
              ),
              if (!widget.allowDelete)
                Padding(
                  padding: EdgeInsets.only(top: _space8),
                  child: Text(
                    _strings.atLeastOneVehicle,
                    style: TextStyle(color: _muted, fontSize: 12),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _pickVehiclePhoto() async {
    final path = await _pickCropAndSaveImage(
      context: context,
      directoryName: 'vehicle_photos',
      prefix: 'vehicle',
    );
    if (path == null) {
      return;
    }
    setState(() => _photoPath = path);
  }

  void _save() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      return;
    }
    final car = CarProfile(
      id: widget.initialCar?.id ?? _createLocalId('car'),
      name: name,
      model: _modelController.text.trim(),
      photoPath: _photoPath,
    );
    final duplicated = widget.existingCars.any(
      (existing) => existing.id != car.id && existing.hasSameIdentityAs(car),
    );
    if (duplicated) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_strings.duplicateVehicle)));
      return;
    }
    Navigator.pop(context, car);
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      backgroundColor: _luxuryBlack,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            _screenPadding,
            _space4,
            _screenPadding,
            _space24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: _dangerSurface,
                  borderRadius: BorderRadius.circular(23),
                ),
                child: Icon(Icons.delete_outline, color: _deepRed),
              ),
              const SizedBox(height: _space16),
              Text(
                _strings.deleteVehicleTitle,
                style: TextStyle(
                  color: _ink,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: _space8),
              Text(
                _strings.deleteVehicleMessage(widget.relatedRecordCount),
                style: TextStyle(color: _muted, height: 1.4),
              ),
              const SizedBox(height: _space16),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                style: FilledButton.styleFrom(
                  backgroundColor: _deepRed,
                  foregroundColor: _dangerForeground,
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(_radiusSm),
                  ),
                ),
                child: Text(_strings.deleteAction),
              ),
              const SizedBox(height: _tileGap),
              OutlinedButton(
                onPressed: () => Navigator.pop(context, false),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _ink,
                  side: BorderSide(color: _line),
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(_radiusSm),
                  ),
                ),
                child: Text(_strings.cancel),
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    Navigator.pop(context, const _DeleteCarAction());
  }
}

class _DeleteCarAction {
  const _DeleteCarAction();
}

class _VehiclePhotoField extends StatelessWidget {
  const _VehiclePhotoField({required this.photoPath, required this.onTap});

  final String? photoPath;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final photoImage = _storedImageProvider(photoPath);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(_radiusSm),
      child: Container(
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(_radiusSm),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(_radiusSm),
          child: AspectRatio(
            aspectRatio: 3 / 2,
            child: photoImage != null
                ? Stack(
                    fit: StackFit.expand,
                    children: [
                      Image(image: photoImage, fit: BoxFit.cover),
                      Positioned(
                        right: 12,
                        bottom: 12,
                        child: _PhotoEditChip(label: _strings.changePhoto),
                      ),
                    ],
                  )
                : Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.add_photo_alternate_outlined, color: _blue),
                      SizedBox(height: _space8),
                      Text(
                        _strings.setVehiclePhoto,
                        style: TextStyle(
                          color: _ink,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: _space4),
                      Text(
                        _strings.optionalPhotoRatio,
                        style: TextStyle(color: _muted, fontSize: 12),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _PhotoEditChip extends StatelessWidget {
  const _PhotoEditChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: _photoChipBackground,
        borderRadius: BorderRadius.circular(_radiusPill),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: _tileGap,
          vertical: _space8,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: _photoChipForeground,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _AddRecordSheet extends StatefulWidget {
  const _AddRecordSheet({
    required this.cars,
    required this.proUnlocked,
    this.initialCarId,
    this.initialRecord,
    this.allowDelete = false,
  });

  final List<CarProfile> cars;
  final bool proUnlocked;
  final String? initialCarId;
  final FuelRecord? initialRecord;
  final bool allowDelete;

  @override
  State<_AddRecordSheet> createState() => _AddRecordSheetState();
}

class _AddRecordSheetState extends State<_AddRecordSheet> {
  final _formKey = GlobalKey<FormState>();
  late String _selectedCarId = _initialSelectedCarId();
  late DateTime _date = widget.initialRecord?.date ?? DateTime.now();
  late bool _isFullTank = widget.initialRecord?.isFullTank ?? true;
  late bool _hasReceipt = widget.initialRecord?.hasReceipt ?? false;
  late String? _receiptPath = widget.initialRecord?.receiptPath;
  late ExpenseCategory _expenseCategory = widget.proUnlocked
      ? widget.initialRecord?.expenseCategory ?? ExpenseCategory.personal
      : ExpenseCategory.personal;
  late int _businessUsePercent = widget.proUnlocked
      ? widget.initialRecord?.businessUsePercent ?? 0
      : 0;

  CarProfile get _selectedCar {
    return widget.cars.firstWhere(
      (car) => car.id == _selectedCarId,
      orElse: () => widget.cars.first,
    );
  }

  String _initialSelectedCarId() {
    final recordCarId = widget.initialRecord?.carId;
    if (recordCarId != null &&
        widget.cars.any((car) => car.id == recordCarId)) {
      return recordCarId;
    }
    final recordCarName = widget.initialRecord?.carName;
    if (recordCarName != null) {
      final matches = widget.cars.where((car) => car.name == recordCarName);
      if (matches.isNotEmpty) {
        return matches.first.id;
      }
    }
    final initialCarId = widget.initialCarId;
    if (initialCarId != null &&
        widget.cars.any((car) => car.id == initialCarId)) {
      return initialCarId;
    }
    return widget.cars.first.id;
  }

  final _odometerController = TextEditingController();
  final _litersController = TextEditingController();
  final _amountController = TextEditingController();
  final _memoController = TextEditingController();

  int? get _previewAmount {
    return _parseUserNumber(_amountController.text)?.round();
  }

  double? get _previewLiters {
    final parsed = _parseUserNumber(_litersController.text);
    if (parsed == null) {
      return null;
    }
    return _activeMeasurementSystem == _MeasurementSystem.us
        ? parsed / 0.2641720524
        : parsed;
  }

  int get _effectiveBusinessUsePercent {
    return switch (_expenseCategory) {
      ExpenseCategory.personal => 0,
      ExpenseCategory.business => 100,
      ExpenseCategory.split => _businessUsePercent.clamp(1, 99).toInt(),
    };
  }

  @override
  void initState() {
    super.initState();
    final record = widget.initialRecord;
    if (record != null) {
      _odometerController.text = _formatInputNumber(
        _displayDistance(record.odometerKm),
        fractionDigits: 0,
      );
      _litersController.text = _formatInputNumber(
        _displayVolume(record.liters),
        fractionDigits: 1,
      );
      _amountController.text = record.amountYen.toString();
      _memoController.text = record.memo;
    }
    _litersController.addListener(_refreshPreview);
    _amountController.addListener(_refreshPreview);
  }

  @override
  void dispose() {
    _litersController.removeListener(_refreshPreview);
    _amountController.removeListener(_refreshPreview);
    _odometerController.dispose();
    _litersController.dispose();
    _amountController.dispose();
    _memoController.dispose();
    super.dispose();
  }

  void _refreshPreview() {
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final bottomPadding = mediaQuery.viewInsets.bottom > 0
        ? mediaQuery.viewInsets.bottom + _space24
        : mediaQuery.padding.bottom + _recordSheetBottomPadding;

    return SafeArea(
      bottom: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          _screenPadding,
          _recordSheetTopPadding,
          _screenPadding,
          bottomPadding,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.close),
                    style: IconButton.styleFrom(
                      foregroundColor: _muted,
                      minimumSize: const Size(40, 40),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.initialRecord == null
                              ? _strings.recordFuel
                              : _strings.editFuelRecord,
                          style: TextStyle(
                            color: _ink,
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: _space4),
                        Text(
                          _strings.quickInputHint,
                          style: TextStyle(color: _muted, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: _tileGap),
                  FilledButton(
                    onPressed: () {
                      _playTapHaptic(_TapHaptic.medium);
                      _save();
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: _blue,
                      foregroundColor: _onAccent,
                      minimumSize: const Size(72, 40),
                      padding: const EdgeInsets.symmetric(
                        horizontal: _cardPadding,
                      ),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(_radiusSm),
                      ),
                    ),
                    child: Text(
                      _strings.save,
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _FuelEntrySummary(
                carName: _selectedCar.displayName,
                amount: _previewAmount,
                liters: _previewLiters,
                date: _date,
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: _QuickToggleCard(
                      selected: _isFullTank,
                      icon: Icons.local_gas_station,
                      title: _strings.fullTank,
                      subtitle: _isFullTank
                          ? _strings.fullTankSubtitle
                          : _strings.referenceFuelSubtitle,
                      onTap: () => setState(() => _isFullTank = !_isFullTank),
                    ),
                  ),
                  const SizedBox(width: _tileGap),
                  Expanded(
                    child: _QuickToggleCard(
                      selected: _hasReceipt,
                      icon: Icons.receipt_long_outlined,
                      title: _strings.receipts,
                      subtitle: _hasReceipt
                          ? _strings.receiptSavedShort
                          : _strings.attachReceipt,
                      onTap: _pickReceipt,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _SelectionField(
                label: _strings.vehicle,
                value: _selectedCar.displayName,
                icon: Icons.directions_car_outlined,
                onTap: _pickCar,
              ),
              const SizedBox(height: 12),
              _SelectionField(
                label: _strings.date,
                value: _formatDateFull(_date),
                icon: Icons.calendar_today_outlined,
                onTap: _pickDate,
              ),
              const SizedBox(height: 12),
              _NumberField(
                controller: _odometerController,
                label: _strings.odometer,
                suffix: _distanceUnit,
                integerOnly: true,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _NumberField(
                      controller: _litersController,
                      label: _strings.fuelAmount,
                      suffix: _volumeUnit,
                    ),
                  ),
                  const SizedBox(width: _tileGap),
                  Expanded(
                    child: _NumberField(
                      controller: _amountController,
                      label: _strings.amount,
                      prefix: '¥',
                      integerOnly: true,
                    ),
                  ),
                ],
              ),
              if (widget.proUnlocked) ...[
                const SizedBox(height: 12),
                _ExpenseSelector(
                  selected: _expenseCategory,
                  businessUsePercent: _effectiveBusinessUsePercent,
                  amount: _previewAmount,
                  onCategoryChanged: (category) {
                    setState(() {
                      _expenseCategory = category;
                      _businessUsePercent = switch (category) {
                        ExpenseCategory.personal => 0,
                        ExpenseCategory.business => 100,
                        ExpenseCategory.split =>
                          _businessUsePercent.clamp(1, 99).toInt(),
                      };
                    });
                  },
                  onPercentChanged: (value) {
                    setState(() {
                      _businessUsePercent = value.round().clamp(1, 99).toInt();
                    });
                  },
                ),
              ],
              const SizedBox(height: 12),
              TextFormField(
                controller: _memoController,
                minLines: 1,
                maxLines: 3,
                decoration: _softInputDecoration(
                  labelText: _strings.note,
                  icon: Icons.notes_outlined,
                ),
              ),
              if (widget.allowDelete) ...[
                const SizedBox(height: 18),
                OutlinedButton.icon(
                  onPressed: _confirmDelete,
                  icon: Icon(Icons.delete_outline),
                  label: Text(_strings.deleteRecord),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _deepRed,
                    side: BorderSide(color: _dangerLine),
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(_radiusSm),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickCar() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      backgroundColor: _luxuryBlack,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            _screenPadding,
            _space4,
            _screenPadding,
            _space20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _strings.selectVehicle,
                style: TextStyle(
                  color: _ink,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: _space12),
              for (final car in widget.cars)
                _PickerOption(
                  label: car.displayName,
                  selected: car.id == _selectedCarId,
                  onTap: () => Navigator.pop(context, car.id),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked == null) {
      return;
    }
    setState(() => _selectedCarId = picked);
  }

  Future<void> _pickDate() async {
    final picked = await showModalBottomSheet<DateTime>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: _luxuryBlack,
      builder: (context) => SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.9,
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  _screenPadding,
                  _space4,
                  _screenPadding,
                  _space20,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _strings.selectDate,
                      style: TextStyle(
                        color: _ink,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: _tileGap),
                    CalendarDatePicker(
                      initialDate: _date,
                      firstDate: DateTime(2000),
                      lastDate: DateTime(2100),
                      onDateChanged: (date) => Navigator.pop(context, date),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
    if (picked == null) {
      return;
    }
    setState(() => _date = picked);
  }

  Future<void> _pickReceipt() async {
    if (_hasReceipt) {
      setState(() {
        _hasReceipt = false;
        _receiptPath = null;
      });
      return;
    }

    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      backgroundColor: _luxuryBlack,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            _screenPadding,
            _space4,
            _screenPadding,
            _space20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _strings.attachReceipt,
                style: TextStyle(
                  color: _ink,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: _space12),
              _PickerOption(
                label: _strings.takePhoto,
                selected: false,
                onTap: () => Navigator.pop(context, ImageSource.camera),
              ),
              _PickerOption(
                label: _strings.choosePhoto,
                selected: false,
                onTap: () => Navigator.pop(context, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null) {
      return;
    }

    final picked = await ImagePicker().pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 1800,
    );
    if (picked == null) {
      return;
    }

    final documents = await _appDocumentsDirectory();
    final receiptsDir = Directory(p.join(documents.path, 'receipts'));
    await receiptsDir.create(recursive: true);
    final extension = p.extension(picked.path).isEmpty
        ? '.jpg'
        : p.extension(picked.path);
    final fileName =
        'receipt_${DateTime.now().millisecondsSinceEpoch}$extension';
    final savedPath = p.join(receiptsDir.path, fileName);
    await File(picked.path).copy(savedPath);

    setState(() {
      _hasReceipt = true;
      _receiptPath = p.join('receipts', fileName);
    });
  }

  void _save() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    Navigator.pop(
      context,
      FuelRecord(
        carId: _selectedCar.id,
        carName: _selectedCar.displayName,
        date: _date,
        odometerKm: _inputDistanceToKm(_odometerController.text),
        liters: _inputVolumeToLiters(_litersController.text),
        amountYen: _parseUserNumber(_amountController.text)!.round(),
        isFullTank: _isFullTank,
        hasReceipt: _hasReceipt,
        receiptPath: _receiptPath,
        memo: _memoController.text.trim(),
        expenseCategory: widget.proUnlocked
            ? _expenseCategory
            : widget.initialRecord?.expenseCategory ?? ExpenseCategory.personal,
        businessUsePercent: widget.proUnlocked
            ? _effectiveBusinessUsePercent
            : widget.initialRecord?.businessUsePercent ?? 0,
      ),
    );
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      backgroundColor: _luxuryBlack,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            _screenPadding,
            _space4,
            _screenPadding,
            _space24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: _dangerSurface,
                  borderRadius: BorderRadius.circular(23),
                ),
                child: Icon(Icons.delete_outline, color: _deepRed),
              ),
              const SizedBox(height: _space16),
              Text(
                _strings.deleteRecordTitle,
                style: TextStyle(
                  color: _ink,
                  fontSize: 24,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: _space8),
              Text(
                _strings.deleteRecordMessage,
                style: TextStyle(color: _muted, height: 1.4),
              ),
              const SizedBox(height: _space16),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                style: FilledButton.styleFrom(
                  backgroundColor: _deepRed,
                  foregroundColor: _dangerForeground,
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(_radiusSm),
                  ),
                ),
                child: Text(_strings.deleteAction),
              ),
              const SizedBox(height: _tileGap),
              OutlinedButton(
                onPressed: () => Navigator.pop(context, false),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _ink,
                  side: BorderSide(color: _line),
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(_radiusSm),
                  ),
                ),
                child: Text(_strings.cancel),
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed != true || !mounted) {
      return;
    }
    Navigator.pop(context, const _DeleteRecordAction());
  }
}

class _FuelEntrySummary extends StatelessWidget {
  const _FuelEntrySummary({
    required this.carName,
    required this.amount,
    required this.liters,
    required this.date,
  });

  final String carName;
  final int? amount;
  final double? liters;
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(_cardPadding),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(_radiusSm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  carName,
                  style: TextStyle(
                    color: _ink,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(_formatDateShort(date), style: TextStyle(color: _muted)),
            ],
          ),
          const SizedBox(height: _space16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Text(
                  amount == null ? _strings.noAmount : _formatYen(amount!),
                  style: TextStyle(
                    color: _ink,
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Text(
                liters == null ? '-- $_volumeUnit' : _formatVolume(liters!),
                style: TextStyle(
                  color: _muted,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QuickToggleCard extends StatelessWidget {
  const _QuickToggleCard({
    required this.selected,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final bool selected;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _PressableScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        constraints: const BoxConstraints(minHeight: 96),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? _blue.withValues(alpha: 0.16) : _panel,
          borderRadius: BorderRadius.circular(_radiusSm),
          border: Border.all(color: selected ? _blue : Colors.transparent),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: selected ? _blue : _muted, size: 22),
                const Spacer(),
                Icon(
                  selected ? Icons.check_circle : Icons.circle_outlined,
                  color: selected ? _blue : _muted,
                  size: 19,
                ),
              ],
            ),
            const SizedBox(height: _space12),
            Text(
              title,
              style: TextStyle(color: _ink, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: _space4),
            Text(subtitle, style: TextStyle(color: _muted, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

class _ExpenseSelector extends StatelessWidget {
  const _ExpenseSelector({
    required this.selected,
    required this.businessUsePercent,
    required this.amount,
    required this.onCategoryChanged,
    required this.onPercentChanged,
  });

  final ExpenseCategory selected;
  final int businessUsePercent;
  final int? amount;
  final ValueChanged<ExpenseCategory> onCategoryChanged;
  final ValueChanged<double> onPercentChanged;

  @override
  Widget build(BuildContext context) {
    final deductibleAmount = amount == null
        ? null
        : (amount! * businessUsePercent / 100).round();

    return Container(
      padding: const EdgeInsets.all(_cardPadding),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(_radiusSm),
        border: Border.all(color: _line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.work_outline, color: _blue, size: 20),
              SizedBox(width: _space8),
              Text(
                _strings.expenseCategory,
                style: TextStyle(
                  color: _ink,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: _tileGap),
          Row(
            children: [
              for (final category in ExpenseCategory.values) ...[
                Expanded(
                  child: _ExpenseChoiceChip(
                    label: category.label,
                    selected: selected == category,
                    onTap: () => onCategoryChanged(category),
                  ),
                ),
                if (category != ExpenseCategory.values.last)
                  const SizedBox(width: _space8),
              ],
            ],
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 180),
            child: selected == ExpenseCategory.split
                ? Padding(
                    key: const ValueKey('split-slider'),
                    padding: const EdgeInsets.only(top: _tileGap),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                _strings.businessUsePercent,
                                style: TextStyle(
                                  color: _muted,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            Text(
                              '$businessUsePercent%',
                              style: TextStyle(
                                color: _ink,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                        Slider(
                          value: businessUsePercent.toDouble(),
                          min: 1,
                          max: 99,
                          divisions: 98,
                          activeColor: _blue,
                          inactiveColor: _line,
                          onChanged: onPercentChanged,
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(key: ValueKey('no-slider')),
          ),
          const SizedBox(height: _space8),
          Text(
            deductibleAmount == null
                ? _strings.deductibleHint
                : _strings.deductibleValue(deductibleAmount),
            style: TextStyle(
              color: _muted,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _ExpenseChoiceChip extends StatelessWidget {
  const _ExpenseChoiceChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _PressableScale(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? _blue : _panelSoft,
          borderRadius: BorderRadius.circular(_radiusSm),
          border: Border.all(color: selected ? _blue : _line),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? _onAccent : _muted,
            fontSize: 13,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}

class _SelectionField extends StatelessWidget {
  const _SelectionField({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return _PressableScale(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 64),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: _panel,
          borderRadius: BorderRadius.circular(_radiusSm),
        ),
        child: Row(
          children: [
            Icon(icon, color: _muted, size: 21),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(label, style: TextStyle(color: _muted, fontSize: 12)),
                  const SizedBox(height: _space4),
                  Text(
                    value,
                    style: TextStyle(
                      color: _ink,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.keyboard_arrow_down, color: _muted),
          ],
        ),
      ),
    );
  }
}

class _PickerOption extends StatelessWidget {
  const _PickerOption({
    required this.label,
    required this.selected,
    required this.onTap,
    this.subtitle,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: _space8),
      child: _PressableScale(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(horizontal: _tileGap),
          decoration: BoxDecoration(
            color: selected ? _blue.withValues(alpha: 0.16) : _panel,
            borderRadius: BorderRadius.circular(_radiusSm),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        color: _ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: _space4),
                      Text(
                        subtitle!,
                        style: TextStyle(color: _muted, fontSize: 12),
                      ),
                    ],
                  ],
                ),
              ),
              if (selected) Icon(Icons.check_circle, color: _blue),
            ],
          ),
        ),
      ),
    );
  }
}

class _NumberField extends StatelessWidget {
  const _NumberField({
    required this.controller,
    required this.label,
    this.prefix,
    this.suffix,
    this.integerOnly = false,
  });

  final TextEditingController controller;
  final String label;
  final String? prefix;
  final String? suffix;
  final bool integerOnly;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.numberWithOptions(decimal: !integerOnly),
      decoration: _softInputDecoration(
        labelText: label,
        prefixText: prefix,
        suffixText: suffix,
      ),
      validator: (value) {
        final text = value?.trim() ?? '';
        if (text.isEmpty) {
          return _strings.inputRequired(label);
        }
        final parsed = _parseUserNumber(text);
        if (parsed == null || parsed <= 0) {
          return _strings.invalidNumber;
        }
        if (integerOnly && parsed % 1 != 0) {
          return _strings.invalidNumber;
        }
        return null;
      },
    );
  }
}

InputDecoration _softInputDecoration({
  required String labelText,
  String? prefixText,
  String? suffixText,
  IconData? icon,
}) {
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(_radiusSm),
    borderSide: BorderSide.none,
  );

  return InputDecoration(
    labelText: labelText,
    prefixText: prefixText,
    suffixText: suffixText,
    prefixIcon: icon == null ? null : Icon(icon, color: _muted, size: 21),
    filled: true,
    fillColor: _panel,
    border: border,
    enabledBorder: border,
    focusedBorder: border.copyWith(
      borderSide: BorderSide(color: _blue, width: 1.4),
    ),
    errorBorder: border.copyWith(
      borderSide: BorderSide(color: _deepRed, width: 1.2),
    ),
    focusedErrorBorder: border.copyWith(
      borderSide: BorderSide(color: _deepRed, width: 1.4),
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
  );
}
