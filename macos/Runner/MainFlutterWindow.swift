import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    traerAjustesDeLucero()
    let flutterViewController = FlutterViewController()
    self.contentViewController = flutterViewController
    // Ventana como la de Windows: 1100 × 780, centrada, y no más pequeña que un móvil.
    self.setContentSize(NSSize(width: 1100, height: 780))
    self.contentMinSize = NSSize(width: 380, height: 600)
    self.title = "Glaux"
    self.center()

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
  }

  /// Lucero ahora es Glaux: el identificador cambió (com.nocheconfy.appEstudios → com.nocheconfy.glaux),
  /// así que los ajustes de antes están en el dominio viejo. Se copian una vez, antes de que arranque
  /// Flutter (solo las claves "flutter.", las de shared_preferences; lo que ya haya no se pisa).
  private func traerAjustesDeLucero() {
    let nuevos = UserDefaults.standard
    if nuevos.bool(forKey: "glaux.ajustesDeLuceroTraidos") { return }
    if let viejos = nuevos.persistentDomain(forName: "com.nocheconfy.appEstudios") {
      for (clave, valor) in viejos where clave.hasPrefix("flutter.") && nuevos.object(forKey: clave) == nil {
        nuevos.set(valor, forKey: clave)
      }
    }
    nuevos.set(true, forKey: "glaux.ajustesDeLuceroTraidos")
  }
}
