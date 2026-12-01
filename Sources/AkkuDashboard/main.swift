import SwiftUI
import ServiceManagement

let arguments = CommandLine.arguments
if let index = arguments.firstIndex(of: "--snapshot"), arguments.count > index + 1 {
    MainActor.assumeIsolated { Snapshot.write(to: arguments[index + 1]) }
} else if arguments.contains("--enable-autostart") {
    do {
        try SMAppService.mainApp.register()
        print("Autostart aktiv")
    } catch {
        print("Autostart fehlgeschlagen: \(error.localizedDescription)")
        exit(1)
    }
} else {
    AkkuDashboardApp.main()
}
