import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    // Icono de temporada (1.8.2): solo si cambia, porque el sistema enseña un aviso cada vez
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "CinammonIcono") else { return }
    let canal = FlutterMethodChannel(name: "cinammon/icono", binaryMessenger: registrar.messenger())
    canal.setMethodCallHandler { call, result in
      guard call.method == "movil", let key = call.arguments as? String else {
        result(FlutterMethodNotImplemented)
        return
      }
      let app = UIApplication.shared
      let nombre: String? = key == "winter" ? nil : "Icono-\(key)"  // winter es el de fábrica (tool/iconos.py BASE)
      if app.supportsAlternateIcons && app.alternateIconName != nombre {
        app.setAlternateIconName(nombre) { _ in }
      }
      result(nil)
    }
  }
}
