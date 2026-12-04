import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate, UIDocumentPickerDelegate {
  private var pdfReportChannel: FlutterMethodChannel?
  private var backupPickerResult: FlutterResult?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if let controller = window?.rootViewController as? FlutterViewController {
      configurePdfReportChannel(binaryMessenger: controller.binaryMessenger)
    }

    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    configurePdfReportChannel(binaryMessenger: engineBridge.applicationRegistrar.messenger())
  }

  private func configurePdfReportChannel(binaryMessenger: FlutterBinaryMessenger) {
    pdfReportChannel = FlutterMethodChannel(
      name: "jp.ayato.kyuuyuCho/pdf_report",
      binaryMessenger: binaryMessenger
    )

    pdfReportChannel?.setMethodCallHandler { [weak self] call, result in
      if call.method == "shareFile" {
        guard let arguments = call.arguments as? [String: Any],
              let path = arguments["path"] as? String else {
          result(
            FlutterError(
              code: "invalid_arguments",
              message: "shareFile expects a path.",
              details: nil
            )
          )
          return
        }

        self?.shareFile(at: path, result: result)
        return
      }

      if call.method == "pickBackupFile" {
        self?.pickBackupFile(result: result)
        return
      }

      if call.method == "documentsDirectoryPath" {
        do {
          let url = try FileManager.default.url(
            for: .documentDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
          )
          result(url.path)
        } catch {
          result(
            FlutterError(
              code: "documents_directory_failed",
              message: error.localizedDescription,
              details: nil
            )
          )
        }
        return
      }

      guard call.method == "saveAnnualReport" else {
        result(FlutterMethodNotImplemented)
        return
      }

      guard let payload = call.arguments as? [String: Any] else {
        result(
          FlutterError(
            code: "invalid_arguments",
            message: "saveAnnualReport expects a dictionary payload.",
            details: nil
          )
        )
        return
      }

      do {
        let url = try AnnualReportPdfWriter.write(payload: payload)
        result(url.path)
      } catch {
        result(
          FlutterError(
            code: "pdf_write_failed",
            message: error.localizedDescription,
            details: nil
          )
        )
      }
    }
  }

  private func shareFile(at path: String, result: @escaping FlutterResult) {
    let fileURL = URL(fileURLWithPath: path)
    guard FileManager.default.fileExists(atPath: fileURL.path) else {
      result(
        FlutterError(
          code: "file_not_found",
          message: "共有するファイルが見つかりませんでした。",
          details: path
        )
      )
      return
    }

    DispatchQueue.main.async { [weak self] in
      guard let self else {
        result(nil)
        return
      }
      let controller = UIActivityViewController(
        activityItems: [fileURL],
        applicationActivities: nil
      )
      guard let presenter = self.activePresenter() else {
        result(
          FlutterError(
            code: "presentation_failed",
            message: "共有シートを表示できませんでした。",
            details: nil
          )
        )
        return
      }
      if let rootView = presenter.view {
        controller.popoverPresentationController?.sourceView = rootView
        controller.popoverPresentationController?.sourceRect = CGRect(
          x: rootView.bounds.midX,
          y: rootView.bounds.maxY - 1,
          width: 1,
          height: 1
        )
      }
      presenter.present(controller, animated: true) {
        result(nil)
      }
    }
  }

  private func pickBackupFile(result: @escaping FlutterResult) {
    DispatchQueue.main.async { [weak self] in
      guard let self else {
        result(nil)
        return
      }
      guard self.backupPickerResult == nil else {
        result(
          FlutterError(
            code: "picker_busy",
            message: "すでにファイル選択を表示しています。",
            details: nil
          )
        )
        return
      }
      guard let presenter = self.activePresenter() else {
        result(
          FlutterError(
            code: "presentation_failed",
            message: "ファイル選択を表示できませんでした。",
            details: nil
          )
        )
        return
      }

      self.backupPickerResult = result
      let picker = UIDocumentPickerViewController(
        documentTypes: ["public.json"],
        in: .import
      )
      picker.delegate = self
      picker.allowsMultipleSelection = false
      presenter.present(picker, animated: true)
    }
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    backupPickerResult?(nil)
    backupPickerResult = nil
  }

  func documentPicker(
    _ controller: UIDocumentPickerViewController,
    didPickDocumentsAt urls: [URL]
  ) {
    guard let result = backupPickerResult else {
      return
    }
    backupPickerResult = nil
    guard let url = urls.first else {
      result(nil)
      return
    }

    let shouldStopAccessing = url.startAccessingSecurityScopedResource()
    defer {
      if shouldStopAccessing {
        url.stopAccessingSecurityScopedResource()
      }
    }

    do {
      let temporaryDirectory = FileManager.default.temporaryDirectory
      let destination = temporaryDirectory.appendingPathComponent(
        "kyuuyu_cho_import_\(UUID().uuidString).json"
      )
      if FileManager.default.fileExists(atPath: destination.path) {
        try FileManager.default.removeItem(at: destination)
      }
      try FileManager.default.copyItem(at: url, to: destination)
      result(destination.path)
    } catch {
      result(
        FlutterError(
          code: "file_copy_failed",
          message: error.localizedDescription,
          details: nil
        )
      )
    }
  }

  private func topViewController(from root: UIViewController?) -> UIViewController? {
    if let navigation = root as? UINavigationController {
      return topViewController(from: navigation.visibleViewController)
    }
    if let tab = root as? UITabBarController {
      return topViewController(from: tab.selectedViewController)
    }
    if let presented = root?.presentedViewController {
      return topViewController(from: presented)
    }
    return root
  }

  private func activePresenter() -> UIViewController? {
    let windows = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap { $0.windows }

    let root = windows.first { $0.isKeyWindow }?.rootViewController
      ?? windows.first { !$0.isHidden && $0.alpha > 0 }?.rootViewController
      ?? window?.rootViewController

    guard let presenter = topViewController(from: root),
          presenter.viewIfLoaded?.window != nil else {
      return nil
    }

    return presenter
  }
}

private enum AnnualReportPdfWriter {
  private static let pageBounds = CGRect(x: 0, y: 0, width: 595.2, height: 841.8)
  private static let margin: CGFloat = 40

  static func write(payload: [String: Any]) throws -> URL {
    let fileManager = FileManager.default
    let documentsURL = try fileManager.url(
      for: .documentDirectory,
      in: .userDomainMask,
      appropriateFor: nil,
      create: true
    )
    let reportsURL = documentsURL.appendingPathComponent("reports", isDirectory: true)
    try fileManager.createDirectory(
      at: reportsURL,
      withIntermediateDirectories: true,
      attributes: nil
    )

    let year = safeFileComponent(textValue(payload["year"], fallback: "unknown"))
    let timestamp = safeFileComponent(currentTimestamp())
    let fileURL = reportsURL.appendingPathComponent(
      "kyuuyu_cho_report_\(year)_\(timestamp).pdf"
    )

    let renderer = UIGraphicsPDFRenderer(bounds: pageBounds)
    try renderer.writePDF(to: fileURL) { context in
      render(payload: payload, context: context)
    }

    return fileURL
  }

  private static func render(payload: [String: Any], context: UIGraphicsPDFRendererContext) {
    let year = textValue(payload["year"], fallback: "Annual")
    let generatedAt = textValue(payload["generatedAt"], fallback: "Generated date unavailable")
    let totals = dictionaryValue(payload["totals"])
    let cars = arrayOfDictionaries(payload["cars"])
    let categories = arrayOfDictionaries(payload["categories"])
    let maintenance = arrayOfDictionaries(payload["maintenance"])
    let records = arrayOfDictionaries(payload["records"])
    let labels = dictionaryValue(payload["labels"])
    let contentWidth = pageBounds.width - (margin * 2)
    var y = margin

    func label(_ key: String, fallback: String) -> String {
      textValue(labels[key], fallback: fallback)
    }

    func beginPage() {
      context.beginPage()
      y = margin
    }

    func ensureSpace(_ height: CGFloat) {
      if y + height > pageBounds.height - margin {
        drawFooter()
        beginPage()
      }
    }

    func drawText(
      _ text: String,
      x: CGFloat = margin,
      width: CGFloat = contentWidth,
      font: UIFont,
      color: UIColor = .black,
      alignment: NSTextAlignment = .left,
      spacingAfter: CGFloat = 8
    ) {
      let paragraph = NSMutableParagraphStyle()
      paragraph.alignment = alignment
      paragraph.lineBreakMode = .byWordWrapping
      let attributes: [NSAttributedString.Key: Any] = [
        .font: font,
        .foregroundColor: color,
        .paragraphStyle: paragraph
      ]
      let height = ceil(
        text.boundingRect(
          with: CGSize(width: width, height: .greatestFiniteMagnitude),
          options: [.usesLineFragmentOrigin, .usesFontLeading],
          attributes: attributes,
          context: nil
        ).height
      )
      ensureSpace(height + spacingAfter)
      text.draw(in: CGRect(x: x, y: y, width: width, height: height), withAttributes: attributes)
      y += height + spacingAfter
    }

    func drawRule(color: UIColor = UIColor(white: 0.84, alpha: 1), spacing: CGFloat = 14) {
      ensureSpace(spacing + 1)
      color.setStroke()
      let path = UIBezierPath()
      path.move(to: CGPoint(x: margin, y: y))
      path.addLine(to: CGPoint(x: pageBounds.width - margin, y: y))
      path.lineWidth = 1
      path.stroke()
      y += spacing
    }

    func drawSectionTitle(_ title: String) {
      drawText(
        title,
        font: .systemFont(ofSize: 16, weight: .semibold),
        color: UIColor(red: 0.08, green: 0.13, blue: 0.20, alpha: 1),
        spacingAfter: 10
      )
    }

    func drawKeyValueGrid(_ items: [(String, String)]) {
      let columnGap: CGFloat = 12
      let columnWidth = (contentWidth - columnGap) / 2
      let rowHeight: CGFloat = 76

      for index in stride(from: 0, to: items.count, by: 2) {
        ensureSpace(rowHeight + 12)
        for column in 0..<2 where index + column < items.count {
          let item = items[index + column]
          let x = margin + CGFloat(column) * (columnWidth + columnGap)
          let rect = CGRect(x: x, y: y, width: columnWidth, height: rowHeight)
          UIColor(red: 0.96, green: 0.98, blue: 0.98, alpha: 1).setFill()
          UIBezierPath(roundedRect: rect, cornerRadius: 8).fill()

          drawInline(
            item.0,
            rect: CGRect(x: rect.minX + 12, y: rect.minY + 13, width: rect.width - 24, height: 16),
            font: .systemFont(ofSize: 10, weight: .semibold),
            color: UIColor(white: 0.38, alpha: 1)
          )
          drawInline(
            item.1,
            rect: CGRect(x: rect.minX + 12, y: rect.minY + 35, width: rect.width - 24, height: 30),
            font: .systemFont(ofSize: 18, weight: .semibold),
            color: UIColor(red: 0.05, green: 0.09, blue: 0.14, alpha: 1)
          )
        }
        y += rowHeight + 12
      }
    }

    func drawTable(headers: [String], rows: [[String]], columnWidths: [CGFloat]) {
      guard headers.count == columnWidths.count else { return }
      let headerHeight: CGFloat = 24
      let rowHeight: CGFloat = 27

      ensureSpace(headerHeight + rowHeight)
      drawTableRow(
        values: headers,
        widths: columnWidths,
        height: headerHeight,
        background: UIColor(red: 0.09, green: 0.15, blue: 0.22, alpha: 1),
        textColor: .white,
        font: .systemFont(ofSize: 9, weight: .semibold)
      )

      if rows.isEmpty {
        drawTableRow(
          values: [label("noData", fallback: "No data available")],
          widths: [contentWidth],
          height: rowHeight,
          background: .white,
          textColor: UIColor(white: 0.35, alpha: 1),
          font: .systemFont(ofSize: 9)
        )
        return
      }

      for (index, row) in rows.enumerated() {
        ensureSpace(rowHeight)
        drawTableRow(
          values: row,
          widths: columnWidths,
          height: rowHeight,
          background: index.isMultiple(of: 2)
            ? UIColor(white: 0.99, alpha: 1)
            : UIColor(red: 0.95, green: 0.97, blue: 0.98, alpha: 1),
          textColor: UIColor(red: 0.08, green: 0.11, blue: 0.16, alpha: 1),
          font: .systemFont(ofSize: 8.5)
        )
      }
    }

    func drawTableRow(
      values: [String],
      widths: [CGFloat],
      height: CGFloat,
      background: UIColor,
      textColor: UIColor,
      font: UIFont
    ) {
      var x = margin
      background.setFill()
      UIRectFill(CGRect(x: margin, y: y, width: contentWidth, height: height))
      for (index, width) in widths.enumerated() {
        let value = index < values.count ? values[index] : ""
        drawInline(
          value,
          rect: CGRect(x: x + 7, y: y + 6, width: width - 14, height: height - 8),
          font: font,
          color: textColor
        )
        x += width
      }
      UIColor(white: 0.90, alpha: 1).setStroke()
      let path = UIBezierPath()
      path.move(to: CGPoint(x: margin, y: y + height))
      path.addLine(to: CGPoint(x: pageBounds.width - margin, y: y + height))
      path.lineWidth = 0.5
      path.stroke()
      y += height
    }

    func drawFooter() {
      let footer = "\(label("appName", fallback: "Kyuuyu Cho")) \(label("annualFuelReport", fallback: "Annual Report"))"
      drawInline(
        footer,
        rect: CGRect(x: margin, y: pageBounds.height - 28, width: contentWidth, height: 12),
        font: .systemFont(ofSize: 8),
        color: UIColor(white: 0.55, alpha: 1),
        alignment: .center
      )
    }

    beginPage()
    drawText(
      label("appName", fallback: "Kyuuyu Cho"),
      font: .systemFont(ofSize: 28, weight: .bold),
      color: UIColor(red: 0.06, green: 0.11, blue: 0.18, alpha: 1),
      spacingAfter: 2
    )
    drawText(
      "\(year) \(label("annualFuelReport", fallback: "Annual Fuel Report"))",
      font: .systemFont(ofSize: 21, weight: .semibold),
      color: UIColor(red: 0.12, green: 0.32, blue: 0.34, alpha: 1),
      spacingAfter: 4
    )
    drawText(
      "\(label("generated", fallback: "Generated")): \(generatedAt)",
      font: .systemFont(ofSize: 10, weight: .regular),
      color: UIColor(white: 0.38, alpha: 1),
      spacingAfter: 16
    )
    drawRule()

    drawSectionTitle(label("annualSummary", fallback: "年間サマリー"))
    drawKeyValueGrid(summaryItems(from: totals, records: records, cars: cars, labels: labels))

    if !categories.isEmpty {
      drawSectionTitle(label("byCategory", fallback: "区分別"))
      let categoryRows = categories.map { category in
        [
          textValue(firstValue(in: category, keys: ["name", "category"]), fallback: "-"),
          textValue(firstValue(in: category, keys: ["recordCount", "count"]), fallback: "-"),
          textValue(firstValue(in: category, keys: ["totalCost", "amount"]), fallback: "-"),
          textValue(firstValue(in: category, keys: ["deductibleCost", "deductibleAmountYen"]), fallback: "-")
        ]
      }
      drawTable(
        headers: [
          label("categoryShort", fallback: "区分"),
          label("records", fallback: "件数"),
          label("totalCost", fallback: "総額"),
          label("deductibleAmount", fallback: "経費対象")
        ],
        rows: categoryRows,
        columnWidths: [180, 70, 130, 135.2]
      )
      y += 18
    }

    if !maintenance.isEmpty {
      drawSectionTitle(label("maintenance", fallback: "維持費"))
      let maintenanceRows = maintenance.map { item in
        [
          textValue(firstValue(in: item, keys: ["name", "kind"]), fallback: "-"),
          textValue(firstValue(in: item, keys: ["recurrence"]), fallback: "-"),
          textValue(firstValue(in: item, keys: ["occurrences", "count"]), fallback: "-"),
          textValue(firstValue(in: item, keys: ["eachAmount", "amount"]), fallback: "-"),
          textValue(firstValue(in: item, keys: ["periodAmount", "totalCost"]), fallback: "-")
        ]
      }
      drawTable(
        headers: [
          label("maintenance", fallback: "維持費"),
          label("occurrences", fallback: "繰り返し"),
          label("records", fallback: "回数"),
          label("perOccurrence", fallback: "1回"),
          label("totalCost", fallback: "期間合計")
        ],
        rows: maintenanceRows,
        columnWidths: [110, 80, 70, 120, 135.2]
      )
      y += 18
    }

    drawSectionTitle(label("byVehicle", fallback: "車両別"))
    let carRows = cars.map { car in
      [
        textValue(firstValue(in: car, keys: ["name", "carName", "title"]), fallback: "Unknown"),
        textValue(firstValue(in: car, keys: ["recordCount", "records", "count"]), fallback: "-"),
        textValue(firstValue(in: car, keys: ["totalCost", "cost", "amount"]), fallback: "-"),
        textValue(firstValue(in: car, keys: ["deductibleCost", "deductibleAmountYen"]), fallback: "-")
      ]
    }
    drawTable(
      headers: [
        label("vehicle", fallback: "車両"),
        label("records", fallback: "件数"),
        label("totalCost", fallback: "総額"),
        label("deductibleAmount", fallback: "経費対象")
      ],
      rows: carRows,
      columnWidths: [220, 70, 110, 115]
    )
    y += 18

    drawSectionTitle(label("fuelHistory", fallback: "給油履歴"))
    let recordRows = records.map { record in
      [
        textValue(firstValue(in: record, keys: ["date", "refueledAt", "createdAt"]), fallback: "-"),
        textValue(firstValue(in: record, keys: ["carName", "car", "vehicle"]), fallback: "-"),
        textValue(firstValue(in: record, keys: ["expenseCategory", "category"]), fallback: "-"),
        textValue(firstValue(in: record, keys: ["volume", "liters", "amount"]), fallback: "-"),
        textValue(firstValue(in: record, keys: ["totalCost", "cost", "payment"]), fallback: "-"),
        textValue(firstValue(in: record, keys: ["deductibleCost", "deductibleAmountYen"]), fallback: "-")
      ]
    }
    drawTable(
      headers: [
        label("date", fallback: "日付"),
        label("vehicle", fallback: "車両"),
        label("categoryShort", fallback: "区分"),
        label("fuelAmount", fallback: "給油量"),
        label("totalCost", fallback: "総額"),
        label("deductibleAmount", fallback: "経費対象")
      ],
      rows: recordRows,
      columnWidths: [74, 128, 52, 72, 94, 95.2]
    )
    drawFooter()
  }

  private static func drawInline(
    _ text: String,
    rect: CGRect,
    font: UIFont,
    color: UIColor,
    alignment: NSTextAlignment = .left
  ) {
    let paragraph = NSMutableParagraphStyle()
    paragraph.alignment = alignment
    paragraph.lineBreakMode = .byTruncatingTail
    text.draw(
      in: rect,
      withAttributes: [
        .font: font,
        .foregroundColor: color,
        .paragraphStyle: paragraph
      ]
    )
  }

  private static func summaryItems(
    from totals: [String: Any],
    records: [[String: Any]],
    cars: [[String: Any]],
    labels: [String: Any]
  ) -> [(String, String)] {
    let preferredKeys = [
      (labelValue("totalCost", fallback: "総額", labels: labels), ["totalCost", "cost", "amount"]),
      (labelValue("deductibleAmount", fallback: "経費対象額", labels: labels), ["deductibleCost", "deductibleAmountYen"]),
      (labelValue("totalVolume", fallback: "給油量", labels: labels), ["totalVolume", "volume", "liters"]),
      (labelValue("receipts", fallback: "レシート", labels: labels), ["receiptCount"])
    ]

    var items = preferredKeys.map { label, keys in
      (label, textValue(firstValue(in: totals, keys: keys), fallback: "-"))
    }
    items.append((labelValue("vehicleCount", fallback: "車両数", labels: labels), "\(cars.count)"))
    items.append((labelValue("records", fallback: "記録件数", labels: labels), "\(records.count)"))
    return items
  }

  private static func labelValue(
    _ key: String,
    fallback: String,
    labels: [String: Any]
  ) -> String {
    textValue(labels[key], fallback: fallback)
  }

  private static func boolText(_ value: Any?) -> String {
    if let bool = value as? Bool {
      return bool ? "あり" : "なし"
    }
    if let number = value as? NSNumber {
      return number.boolValue ? "あり" : "なし"
    }
    return "なし"
  }

  private static func dictionaryValue(_ value: Any?) -> [String: Any] {
    value as? [String: Any] ?? [:]
  }

  private static func arrayOfDictionaries(_ value: Any?) -> [[String: Any]] {
    value as? [[String: Any]] ?? []
  }

  private static func firstValue(in dictionary: [String: Any], keys: [String]) -> Any? {
    for key in keys where dictionary[key] != nil {
      return dictionary[key]
    }
    return nil
  }

  private static func textValue(_ value: Any?, fallback: String) -> String {
    switch value {
    case let string as String:
      return string.isEmpty ? fallback : string
    case let number as NSNumber:
      return number.stringValue
    case let date as Date:
      return ISO8601DateFormatter().string(from: date)
    case let value?:
      return String(describing: value)
    case nil:
      return fallback
    }
  }

  private static func currentTimestamp() -> String {
    let formatter = DateFormatter()
    formatter.locale = Locale(identifier: "en_US_POSIX")
    formatter.dateFormat = "yyyyMMdd_HHmmss"
    return formatter.string(from: Date())
  }

  private static func safeFileComponent(_ value: String) -> String {
    let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-_"))
    let sanitized = value.unicodeScalars.map { allowed.contains($0) ? String($0) : "_" }.joined()
    return sanitized.isEmpty ? "unknown" : sanitized
  }
}
