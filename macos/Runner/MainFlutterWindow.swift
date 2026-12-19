import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)

    // Icono de temporada en el Dock mientras la app está abierta (1.8.2)
    let canal = FlutterMethodChannel(name: "cinammon/icono", binaryMessenger: flutterViewController.engine.binaryMessenger)
    canal.setMethodCallHandler { call, result in
      guard call.method == "png", let datos = call.arguments as? FlutterStandardTypedData, let imagen = NSImage(data: datos.data) else {
        result(FlutterMethodNotImplemented)
        return
      }
      NSApp.applicationIconImage = imagen
      result(nil)
    }

    super.awakeFromNib()
  }
}
