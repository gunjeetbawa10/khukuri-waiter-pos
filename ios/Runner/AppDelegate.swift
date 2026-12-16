import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  private let sumUp = SumUpBridge()

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    if let registrar = registrar(forPlugin: "SumUpBridge") {
      sumUp.attach(messenger: registrar.messenger())
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  override func application(
    _ app: UIApplication,
    open url: URL,
    options: [UIApplication.OpenURLOptionsKey: Any] = [:]
  ) -> Bool {
    if sumUp.handle(url) { return true }
    return super.application(app, open: url, options: options)
  }
}
