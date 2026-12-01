import SwiftUI

struct AkkuDashboardApp: App {
    @StateObject private var model = BatteryModel()

    var body: some Scene {
        MenuBarExtra {
            DashboardView(model: model)
        } label: {
            MenuBarLabel(model: model)
        }
        .menuBarExtraStyle(.window)
    }
}

@MainActor
enum Snapshot {
    static func write(to path: String) {
        let view = DashboardView(model: BatteryModel(live: false))
            .background(Color(nsColor: .windowBackgroundColor))
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2
        guard let tiff = renderer.nsImage?.tiffRepresentation,
              let png = NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:]) else {
            FileHandle.standardError.write(Data("Snapshot fehlgeschlagen\n".utf8))
            exit(1)
        }
        try? png.write(to: URL(fileURLWithPath: path))
    }
}
