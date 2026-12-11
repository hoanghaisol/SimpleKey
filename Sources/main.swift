import Cocoa
import InputMethodKit

let connectionName = Bundle.main.infoDictionary?["InputMethodConnectionName"] as? String ?? "SimpleKey_Connection"
let server = IMKServer(name: connectionName, bundleIdentifier: Bundle.main.bundleIdentifier)

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
AppState.shared.setup()
app.run()
