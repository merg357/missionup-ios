import UIKit
import Capacitor

/// Bridge view controller for MissionUp. Registers the app-local
/// MissionUpBridgePlugin plugin before the page loads.
class ViewController: CAPBridgeViewController {
    override func capacitorDidLoad() {
        bridge?.registerPluginInstance(MissionUpBridgePlugin())
    }
}
