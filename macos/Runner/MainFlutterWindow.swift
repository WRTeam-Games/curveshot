import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  override func awakeFromNib() {
    let flutterViewController = FlutterViewController()
    self.contentViewController = flutterViewController

    // Default 1280x720 window, never smaller than 960x540, centred on screen.
    self.title = "CurveShot"
    self.setContentSize(NSSize(width: 1280, height: 720))
    self.contentMinSize = NSSize(width: 960, height: 540)
    self.minSize = self.frameRect(forContentRect: NSRect(x: 0, y: 0, width: 960, height: 540)).size
    self.center()

    RegisterGeneratedPlugins(registry: flutterViewController)

    super.awakeFromNib()
  }
}
