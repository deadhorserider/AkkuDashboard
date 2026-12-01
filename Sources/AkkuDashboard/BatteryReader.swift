import Foundation
import IOKit

struct BatterySnapshot {
    var percent: Int
    var externalConnected: Bool
    var fullyCharged: Bool
    var cycleCount: Int
    var designCycleCount: Int?
    var volts: Double
    var milliamps: Double
    var minutesRemaining: Int?
    var designCapacity: Int?
    var fullChargeCapacity: Int?
    var nominalCapacity: Int?
    var adapterInWatts: Double?
    var systemLoadWatts: Double?
    var adapterWatts: Int?
    var adapterVolts: Double?
    var adapterAmps: Double?

    var batteryWatts: Double { volts * milliamps / 1000 }

    enum Flow { case charging, drainingOnAdapter, idleOnAdapter, onBattery }

    // The system's IsCharging flag stays set while a weak adapter is plugged in, even when the battery is draining.
    var flow: Flow {
        guard externalConnected else { return .onBattery }
        if milliamps > 5 { return .charging }
        if milliamps < -5 { return .drainingOnAdapter }
        return .idleOnAdapter
    }

    var systemWatts: Double {
        if let load = systemLoadWatts, load > 0 { return load }
        return max(0, -batteryWatts)
    }

    var isWeakAdapter: Bool {
        guard externalConnected, let watts = adapterWatts else { return false }
        return watts < 30
    }
}

enum BatteryReader {
    static func read() -> BatterySnapshot? {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSmartBattery"))
        guard service != 0 else { return nil }
        defer { IOObjectRelease(service) }

        var unmanaged: Unmanaged<CFMutableDictionary>?
        guard IORegistryEntryCreateCFProperties(service, &unmanaged, kCFAllocatorDefault, 0) == KERN_SUCCESS,
              let props = unmanaged?.takeRetainedValue() as? [String: Any] else { return nil }

        func int(_ dict: [String: Any], _ key: String) -> Int? {
            (dict[key] as? NSNumber).map { Int($0.int64Value) }
        }
        func bool(_ key: String) -> Bool { (props[key] as? Bool) ?? false }

        let data = props["BatteryData"] as? [String: Any] ?? [:]
        let telemetry = props["PowerTelemetryData"] as? [String: Any] ?? [:]
        let adapter = props["AdapterDetails"] as? [String: Any] ?? [:]
        let external = bool("ExternalConnected")

        let remaining = int(props, "TimeRemaining")
        let minutes = remaining.flatMap { (1..<65535).contains($0) ? $0 : nil }

        return BatterySnapshot(
            percent: int(props, "CurrentCapacity") ?? 0,
            externalConnected: external,
            fullyCharged: bool("FullyCharged"),
            cycleCount: int(props, "CycleCount") ?? 0,
            designCycleCount: int(props, "DesignCycleCount9C"),
            volts: Double(int(props, "Voltage") ?? 0) / 1000,
            milliamps: Double(int(props, "Amperage") ?? 0),
            minutesRemaining: minutes,
            designCapacity: int(data, "DesignCapacity"),
            fullChargeCapacity: int(data, "FullChargeCapacity"),
            nominalCapacity: int(data, "NominalChargeCapacity"),
            adapterInWatts: external ? int(telemetry, "SystemPowerIn").map { Double($0) / 1000 } : nil,
            systemLoadWatts: int(telemetry, "SystemLoad").map { Double($0) / 1000 },
            adapterWatts: external ? int(adapter, "Watts") : nil,
            adapterVolts: external ? int(adapter, "AdapterVoltage").map { Double($0) / 1000 } : nil,
            adapterAmps: external ? int(adapter, "Current").map { Double($0) / 1000 } : nil
        )
    }

    static func systemHealthPercent() -> Int? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/sbin/system_profiler")
        process.arguments = ["SPPowerDataType", "-json"]
        let pipe = Pipe()
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice
        guard (try? process.run()) != nil else { return nil }
        let output = pipe.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()

        guard let root = try? JSONSerialization.jsonObject(with: output) as? [String: Any],
              let items = root["SPPowerDataType"] as? [[String: Any]] else { return nil }
        for item in items {
            if let health = item["sppower_battery_health_info"] as? [String: Any],
               let text = health["sppower_battery_health_maximum_capacity"] as? String {
                return Int(text.filter(\.isNumber))
            }
        }
        return nil
    }
}
