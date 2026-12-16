import Flutter
import UIKit

/// Hands a bill to the SumUp app with its URL scheme and waits for SumUp to
/// open this app again on the callback URL.
final class SumUpBridge {
  static let callbackScheme = "khukuripos"
  private static let callbackHost = "sumup-result"

  private var pending: FlutterResult?
  private var foreignId = ""
  private var leftForSumUp = false
  private var activeObserver: NSObjectProtocol?

  func attach(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "com.waiterpos/sumup", binaryMessenger: messenger)
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "checkout" else {
        result(FlutterMethodNotImplemented)
        return
      }
      self?.checkout(arguments: call.arguments as? [String: Any] ?? [:], result: result)
    }
    activeObserver = NotificationCenter.default.addObserver(
      forName: UIApplication.didBecomeActiveNotification,
      object: nil,
      queue: .main
    ) { [weak self] _ in
      self?.returnedWithoutAnswer()
    }
  }

  private func checkout(arguments: [String: Any], result: @escaping FlutterResult) {
    if pending != nil {
      result(FlutterError(code: "busy", message: "A card payment is already in progress.", details: nil))
      return
    }
    let affiliateKey = arguments["affiliateKey"] as? String ?? ""
    let amountPence = arguments["amountPence"] as? Int ?? 0
    let title = arguments["title"] as? String ?? "Table"
    let foreignId = arguments["foreignId"] as? String ?? UUID().uuidString

    if affiliateKey.isEmpty {
      result(Self.failure("Add the SumUp affiliate key before taking a card."))
      return
    }
    if amountPence < 100 {
      result(Self.failure("SumUp needs a bill of at least £1.00."))
      return
    }
    guard let url = paymentURL(
      affiliateKey: affiliateKey,
      amountPence: amountPence,
      title: title,
      foreignId: foreignId
    ) else {
      result(Self.failure("Could not build the SumUp payment."))
      return
    }
    guard UIApplication.shared.canOpenURL(url) else {
      result(Self.failure("Install the SumUp app on this iPhone and sign in, then try again."))
      return
    }

    pending = result
    self.foreignId = foreignId
    leftForSumUp = false
    UIApplication.shared.open(url, options: [:]) { [weak self] opened in
      guard let self else { return }
      if opened {
        self.leftForSumUp = true
      } else {
        self.finish(success: false, transactionCode: nil, message: "The SumUp app did not open.")
      }
    }
  }

  private func paymentURL(
    affiliateKey: String,
    amountPence: Int,
    title: String,
    foreignId: String
  ) -> URL? {
    let callback = "\(Self.callbackScheme)://\(Self.callbackHost)"
    var components = URLComponents()
    components.scheme = "sumupmerchant"
    components.host = "pay"
    components.path = "/1.0"
    components.queryItems = [
      URLQueryItem(name: "amount", value: String(format: "%d.%02d", amountPence / 100, amountPence % 100)),
      URLQueryItem(name: "currency", value: "GBP"),
      URLQueryItem(name: "affiliate-key", value: affiliateKey),
      URLQueryItem(name: "app-id", value: Bundle.main.bundleIdentifier ?? ""),
      URLQueryItem(name: "title", value: title),
      URLQueryItem(name: "foreign-tx-id", value: foreignId),
      URLQueryItem(name: "skip-screen-success", value: "true"),
      URLQueryItem(name: "callbacksuccess", value: callback),
      URLQueryItem(name: "callbackfail", value: callback),
    ]
    return components.url
  }

  /// Returns true when the URL was a SumUp result for this app.
  func handle(_ url: URL) -> Bool {
    guard url.scheme == Self.callbackScheme, url.host == Self.callbackHost else { return false }
    let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
    func value(_ name: String) -> String? {
      items.first(where: { $0.name == name })?.value
    }
    if let returnedId = value("foreign-tx-id"), !foreignId.isEmpty, returnedId != foreignId {
      return true
    }
    let success = value("smp-status") == "success"
    finish(
      success: success,
      transactionCode: value("smp-tx-code"),
      message: success ? "Paid" : (value("smp-message") ?? "The card was not charged.")
    )
    return true
  }

  private func returnedWithoutAnswer() {
    guard pending != nil, leftForSumUp else { return }
    DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) { [weak self] in
      guard let self, self.pending != nil, self.leftForSumUp else { return }
      self.finish(
        success: false,
        transactionCode: nil,
        message: "SumUp did not send a result. Check the sales list in SumUp before charging again."
      )
    }
  }

  private func finish(success: Bool, transactionCode: String?, message: String) {
    guard let result = pending else { return }
    pending = nil
    leftForSumUp = false
    foreignId = ""
    result([
      "success": success,
      "transactionCode": transactionCode as Any,
      "message": message,
    ])
  }

  private static func failure(_ message: String) -> [String: Any] {
    ["success": false, "transactionCode": NSNull(), "message": message]
  }
}
