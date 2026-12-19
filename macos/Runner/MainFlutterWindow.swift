import Cocoa
import CryptoKit
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    let windowFrame = self.frame
    self.contentViewController = flutterViewController
    self.setFrame(windowFrame, display: true)

    RegisterGeneratedPlugins(registry: flutterViewController)

    // Icono de temporada: en el Dock (1.8.2) y en el propio programa, para que se vea también cerrada (1.8.3)
    let canal = FlutterMethodChannel(name: "cinammon/icono", binaryMessenger: flutterViewController.engine.binaryMessenger)
    canal.setMethodCallHandler { call, result in
      guard call.method == "png", let datos = call.arguments as? FlutterStandardTypedData, let imagen = NSImage(data: datos.data) else {
        result(FlutterMethodNotImplemented)
        return
      }
      NSApp.applicationIconImage = imagen
      MainFlutterWindow.dejaPuesto(imagen, datos.data)
      result(nil)
    }

    super.awakeFromNib()
  }

  /// Como «Obtener información» → pegar un icono. Solo se escribe si ha cambiado o si se ha instalado otra versión encima.
  /// Si la app está en un sitio donde no se puede escribir (el disco de instalación), se queda el de fábrica.
  private static func dejaPuesto(_ imagen: NSImage, _ datos: Data) {
    let app = Bundle.main.bundlePath
    let huella = SHA256.hash(data: datos).map { String(format: "%02x", $0) }.joined()
    let ya = FileManager.default.fileExists(atPath: app + "/Icon\r")
    if ya && UserDefaults.standard.string(forKey: "iconoPuesto") == huella { return }
    let ok = NSWorkspace.shared.setIcon(imagen, forFile: app, options: [])
    if ok { UserDefaults.standard.set(huella, forKey: "iconoPuesto") }
    NSLog("Icono con la app cerrada: %@", ok ? "puesto" : "no se puede escribir")
  }
}
