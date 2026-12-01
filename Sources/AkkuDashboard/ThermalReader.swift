import Foundation

@_silgen_name("IOHIDEventSystemClientCreate")
private func IOHIDEventSystemClientCreate(_ allocator: CFAllocator?) -> Unmanaged<AnyObject>
@_silgen_name("IOHIDEventSystemClientSetMatching")
private func IOHIDEventSystemClientSetMatching(_ client: AnyObject, _ match: CFDictionary) -> Int32
@_silgen_name("IOHIDEventSystemClientCopyServices")
private func IOHIDEventSystemClientCopyServices(_ client: AnyObject) -> Unmanaged<CFArray>?
@_silgen_name("IOHIDServiceClientCopyProperty")
private func IOHIDServiceClientCopyProperty(_ service: AnyObject, _ key: CFString) -> Unmanaged<CFTypeRef>?
@_silgen_name("IOHIDServiceClientCopyEvent")
private func IOHIDServiceClientCopyEvent(_ service: AnyObject, _ type: Int64, _ options: Int32, _ timestamp: Int64) -> Unmanaged<AnyObject>?
@_silgen_name("IOHIDEventGetFloatValue")
private func IOHIDEventGetFloatValue(_ event: AnyObject, _ field: Int32) -> Double

// AppleSmartBattery no longer publishes a temperature, so it comes from the HID thermal sensors (private API).
final class ThermalReader {
    private static let temperatureEvent: Int64 = 15
    private let client: AnyObject

    init() {
        client = IOHIDEventSystemClientCreate(kCFAllocatorDefault).takeRetainedValue()
        let match: [String: Any] = ["PrimaryUsagePage": 0xff00, "PrimaryUsage": 5]
        _ = IOHIDEventSystemClientSetMatching(client, match as CFDictionary)
    }

    func batteryTemperature() -> Double? {
        guard let services = IOHIDEventSystemClientCopyServices(client)?.takeRetainedValue() as? [AnyObject] else { return nil }
        var values: [Double] = []
        for service in services {
            guard let name = IOHIDServiceClientCopyProperty(service, "Product" as CFString)?.takeRetainedValue() as? String,
                  name.localizedCaseInsensitiveContains("battery"),
                  let event = IOHIDServiceClientCopyEvent(service, Self.temperatureEvent, 0, 0)?.takeRetainedValue() else { continue }
            let celsius = IOHIDEventGetFloatValue(event, Int32(Self.temperatureEvent << 16))
            if celsius > 0, celsius < 100 { values.append(celsius) }
        }
        return values.isEmpty ? nil : values.reduce(0, +) / Double(values.count)
    }
}
