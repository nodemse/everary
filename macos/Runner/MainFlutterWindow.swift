import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    // Moteur créé à la main pour activer le multi-vues AVANT d'y attacher un
    // FlutterViewController : sinon la création d'une 2e fenêtre (second écran,
    // API WindowController de Flutter) plante avec
    // "Multiview can only be enabled before adding any view controllers."
    // `enableMultiView` n'est pas exposé dans les headers publics, d'où le sélecteur.
    let engine = FlutterEngine(name: "everary", project: nil)
    let enableMultiView = NSSelectorFromString("enableMultiView")
    if engine.responds(to: enableMultiView) {
      engine.perform(enableMultiView)
    }
    // Le moteur doit tourner AVANT d'y attacher la vue (sinon FlutterEngineAddView
    // échoue : "Engine handle was invalid"). En mode multi-vues, cette vue n'est
    // PAS la vue implicite (id 0) : côté Dart, main.dart l'affiche via runWidget + View.
    engine.run(withEntrypoint: nil)
    let flutterViewController = FlutterViewController(engine: engine, nibName: nil, bundle: nil)
    self.contentViewController = flutterViewController

    // Titre de la fenêtre
    self.title = "Everary"

    // Taille minimale de la fenêtre (comme Windows: 400x420)
    self.minSize = NSSize(width: 400, height: 420)

    // Taille par défaut de la fenêtre (1280x720)
    let defaultWidth: CGFloat = 1280
    let defaultHeight: CGFloat = 720

    // Centrer la fenêtre sur l'écran principal
    if let screen = NSScreen.main {
      let screenFrame = screen.visibleFrame
      let originX = screenFrame.origin.x + (screenFrame.width - defaultWidth) / 2
      let originY = screenFrame.origin.y + (screenFrame.height - defaultHeight) / 2
      let windowFrame = NSRect(x: originX, y: originY, width: defaultWidth, height: defaultHeight)
      self.setFrame(windowFrame, display: true)
    } else {
      self.setFrame(NSRect(x: 0, y: 0, width: defaultWidth, height: defaultHeight), display: true)
      self.center()
    }

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
  }
}
