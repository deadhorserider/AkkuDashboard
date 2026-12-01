import Foundation

struct ChargeSample: Codable, Identifiable {
    var time: Date
    var percent: Int
    var id: Date { time }
}

@MainActor
final class BatteryModel: ObservableObject {
    @Published private(set) var snapshot: BatterySnapshot?
    @Published private(set) var temperature: Double?
    @Published private(set) var healthPercent: Int?
    @Published private(set) var lowPowerMode = false
    @Published private(set) var history: [ChargeSample] = []

    static let historyWindow: TimeInterval = 6 * 3600

    private let thermal = ThermalReader()
    private let recordsHistory: Bool
    private var timer: Timer?
    private var lastHealthCheck = Date.distantPast

    private static let historyURL: URL = {
        let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("AkkuDashboard", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("history.json")
    }()

    init(live: Bool = true) {
        recordsHistory = live
        if let data = try? Data(contentsOf: Self.historyURL),
           let saved = try? JSONDecoder().decode([ChargeSample].self, from: data) {
            history = saved
        }
        refresh()
        guard live else {
            healthPercent = BatteryReader.systemHealthPercent()
            return
        }
        timer = Timer.scheduledTimer(withTimeInterval: 10, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.refresh() }
        }
        timer?.tolerance = 2
    }

    var recentHistory: [ChargeSample] {
        let cutoff = Date().addingTimeInterval(-Self.historyWindow)
        return history.filter { $0.time >= cutoff }
    }

    private func refresh() {
        snapshot = BatteryReader.read()
        temperature = thermal.batteryTemperature()
        lowPowerMode = ProcessInfo.processInfo.isLowPowerModeEnabled
        guard recordsHistory else { return }

        let now = Date()
        if let snapshot, now.timeIntervalSince(history.last?.time ?? .distantPast) >= 60 {
            history.append(ChargeSample(time: now, percent: snapshot.percent))
            let cutoff = now.addingTimeInterval(-24 * 3600)
            history.removeAll { $0.time < cutoff }
            if let data = try? JSONEncoder().encode(history) {
                try? data.write(to: Self.historyURL, options: .atomic)
            }
        }
        if now.timeIntervalSince(lastHealthCheck) >= 6 * 3600 {
            lastHealthCheck = now
            Task.detached(priority: .utility) {
                let percent = BatteryReader.systemHealthPercent()
                await MainActor.run { [weak self] in self?.healthPercent = percent }
            }
        }
    }
}
