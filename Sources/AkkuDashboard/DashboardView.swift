import SwiftUI
import Charts
import ServiceManagement

private func number(_ value: Double, digits: Int = 1) -> String {
    value.formatted(.number.precision(.fractionLength(digits)))
}

private func signedWatts(_ value: Double) -> String {
    let rounded = (value * 10).rounded() / 10
    return (rounded > 0 ? "+" : "") + number(rounded) + " W"
}

private func duration(minutes: Int) -> String {
    minutes >= 60 ? "\(minutes / 60) h \(minutes % 60) min" : "\(minutes) min"
}

private func flowIcon(_ flow: BatterySnapshot.Flow) -> String {
    switch flow {
    case .charging: return "bolt.fill"
    case .drainingOnAdapter: return "bolt.slash.fill"
    case .idleOnAdapter: return "powerplug.fill"
    case .onBattery: return "battery.75percent"
    }
}

private func chargeColor(_ percent: Int) -> Color {
    switch percent {
    case ...20: return .red
    case ...40: return .orange
    default: return .green
    }
}

struct MenuBarLabel: View {
    @ObservedObject var model: BatteryModel

    var body: some View {
        if let snapshot = model.snapshot {
            HStack(spacing: 3) {
                Image(systemName: flowIcon(snapshot.flow))
                Text(signedWatts(snapshot.batteryWatts))
            }
        } else {
            Image(systemName: "battery.0percent")
        }
    }
}

struct DashboardView: View {
    @ObservedObject var model: BatteryModel
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let snapshot = model.snapshot {
                header(snapshot)
                if snapshot.isWeakAdapter { weakAdapterNotice(snapshot) }
                powerFlow(snapshot)
                chart
                tiles(snapshot)
            } else {
                Text("Kein Akku gefunden.")
                    .foregroundStyle(.secondary)
            }
            Divider()
            footer
        }
        .padding(16)
        .frame(width: 340)
    }

    private func header(_ snapshot: BatterySnapshot) -> some View {
        HStack(spacing: 16) {
            ZStack {
                Circle().stroke(Color.primary.opacity(0.1), lineWidth: 9)
                Circle()
                    .trim(from: 0, to: CGFloat(snapshot.percent) / 100)
                    .stroke(chargeColor(snapshot.percent), style: StrokeStyle(lineWidth: 9, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                HStack(alignment: .firstTextBaseline, spacing: 1) {
                    Text("\(snapshot.percent)")
                        .font(.system(size: 30, weight: .semibold, design: .rounded))
                    Text("%")
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 92, height: 92)

            VStack(alignment: .leading, spacing: 4) {
                Label(statusTitle(snapshot), systemImage: flowIcon(snapshot.flow))
                    .font(.title3.weight(.semibold))
                if let minutes = snapshot.minutesRemaining, snapshot.flow != .idleOnAdapter {
                    Text(snapshot.flow == .charging ? "Voll in \(duration(minutes: minutes))" : "Noch \(duration(minutes: minutes))")
                        .foregroundStyle(.secondary)
                }
                Text(adapterLine(snapshot))
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
    }

    private func statusTitle(_ snapshot: BatterySnapshot) -> String {
        switch snapshot.flow {
        case .charging: return "Lädt"
        case .drainingOnAdapter: return "Entlädt am Netzteil"
        case .idleOnAdapter: return snapshot.fullyCharged ? "Voll geladen" : "Laden pausiert"
        case .onBattery: return "Batteriebetrieb"
        }
    }

    private func adapterLine(_ snapshot: BatterySnapshot) -> String {
        guard snapshot.externalConnected else { return "Kein Netzteil" }
        guard let watts = snapshot.adapterWatts else { return "Netzteil angeschlossen" }
        var line = "Netzteil \(watts) W"
        if let volts = snapshot.adapterVolts, let amps = snapshot.adapterAmps {
            line += " (\(number(volts)) V, \(number(amps)) A)"
        }
        return line
    }

    private func weakAdapterNotice(_ snapshot: BatterySnapshot) -> some View {
        Label("Schwaches Netzteil mit \(snapshot.adapterWatts ?? 0) W. "
              + (snapshot.flow == .drainingOnAdapter
                 ? "Der Mac verbraucht gerade mehr, der Akku entlädt sich."
                 : "Der Akku lädt nur langsam."),
              systemImage: "exclamationmark.triangle.fill")
            .font(.callout)
            .foregroundStyle(.orange)
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
    }

    private func powerFlow(_ snapshot: BatterySnapshot) -> some View {
        HStack(spacing: 8) {
            flowCell("Netzteil", snapshot.adapterInWatts.map { number($0) + " W" } ?? "–", .primary)
            flowCell("System", number(snapshot.systemWatts) + " W", .primary)
            flowCell("Akku", signedWatts(snapshot.batteryWatts), batteryFlowColor(snapshot))
        }
    }

    private func batteryFlowColor(_ snapshot: BatterySnapshot) -> Color {
        if snapshot.batteryWatts > 0.05 { return .green }
        if snapshot.batteryWatts < -0.05 { return .orange }
        return .primary
    }

    private func flowCell(_ title: String, _ value: String, _ color: Color) -> some View {
        VStack(spacing: 2) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(.title3, design: .rounded).weight(.semibold))
                .foregroundStyle(color)
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 8))
    }

    private var chart: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Ladestand der letzten 6 Stunden")
                .font(.caption)
                .foregroundStyle(.secondary)
            let samples = model.recentHistory
            if samples.count < 2 {
                Text("Der Verlauf wird ab jetzt aufgezeichnet.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, minHeight: 90)
            } else {
                Chart(samples) { sample in
                    AreaMark(x: .value("Zeit", sample.time), y: .value("Ladung", sample.percent))
                        .foregroundStyle(LinearGradient(colors: [.green.opacity(0.35), .green.opacity(0.02)],
                                                        startPoint: .top, endPoint: .bottom))
                    LineMark(x: .value("Zeit", sample.time), y: .value("Ladung", sample.percent))
                        .foregroundStyle(.green)
                        .lineStyle(StrokeStyle(lineWidth: 2))
                }
                .chartYScale(domain: 0...100)
                .chartYAxis {
                    AxisMarks(values: [0, 50, 100]) { value in
                        AxisGridLine()
                        AxisValueLabel {
                            if let percent = value.as(Int.self) { Text("\(percent) %") }
                        }
                    }
                }
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 3)) { _ in
                        AxisGridLine()
                        AxisValueLabel(format: .dateTime.hour().minute())
                    }
                }
                .frame(height: 90)
            }
        }
    }

    private func tiles(_ snapshot: BatterySnapshot) -> some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible())], spacing: 8) {
            tile("Maximale Kapazität", healthValue(snapshot), capacityDetail(snapshot))
            tile("Ladezyklen", "\(snapshot.cycleCount)",
                 snapshot.designCycleCount.map { "ausgelegt auf \($0.formatted())" } ?? "")
            tile("Temperatur", model.temperature.map { number($0) + " °C" } ?? "–", temperatureDetail)
            tile("Spannung", number(snapshot.volts, digits: 2) + " V",
                 "Strom \(Int(snapshot.milliamps).formatted(.number.sign(strategy: .always(includingZero: false)))) mA")
        }
    }

    private func healthValue(_ snapshot: BatterySnapshot) -> String {
        if let percent = model.healthPercent { return "\(percent) %" }
        if let nominal = snapshot.nominalCapacity, let design = snapshot.designCapacity, design > 0 {
            return "\(Int((Double(nominal) / Double(design) * 100).rounded())) %"
        }
        return "–"
    }

    private func capacityDetail(_ snapshot: BatterySnapshot) -> String {
        guard let full = snapshot.fullChargeCapacity, let design = snapshot.designCapacity else { return "" }
        return "\(full.formatted()) von \(design.formatted()) mAh"
    }

    private var temperatureDetail: String {
        guard let celsius = model.temperature else { return "" }
        switch celsius {
        case ..<35: return "normal"
        case ..<40: return "warm"
        default: return "heiß"
        }
    }

    private func tile(_ title: String, _ value: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(.title3, design: .rounded).weight(.semibold))
                .monospacedDigit()
            Text(detail)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(Color.primary.opacity(0.06), in: RoundedRectangle(cornerRadius: 8))
    }

    private var footer: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("Energiesparmodus")
                Spacer()
                Text(model.lowPowerMode ? "An" : "Aus")
                    .foregroundStyle(.secondary)
            }
            Toggle("Beim Anmelden starten", isOn: Binding(
                get: { launchAtLogin },
                set: { enabled in
                    if enabled {
                        try? SMAppService.mainApp.register()
                    } else {
                        try? SMAppService.mainApp.unregister()
                    }
                    launchAtLogin = SMAppService.mainApp.status == .enabled
                }
            ))
            .toggleStyle(.switch)
            .controlSize(.small)
            .frame(maxWidth: .infinity, alignment: .leading)
            HStack {
                Button("Batterie-Einstellungen …") {
                    NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.Battery-Settings.extension")!)
                }
                Spacer()
                Button("Beenden") { NSApplication.shared.terminate(nil) }
            }
        }
    }
}
