import SwiftUI
import UIKit
import CoreMotion
import Darwin

@main
struct DroidInfoIOSApp: App {
    var body: some Scene {
        WindowGroup { ContentView() }
    }
}

private enum Page: String, CaseIterable, Identifiable {
    case overview = "Обзор", device = "Устройство", system = "Система"
    case display = "Экран", battery = "Батарея", sensors = "Датчики"
    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .overview: return "square.grid.2x2.fill"
        case .device: return "iphone.gen3"
        case .system: return "gearshape.2.fill"
        case .display: return "rectangle.inset.filled"
        case .battery: return "battery.100percent"
        case .sensors: return "gyroscope"
        }
    }
}

private struct Spec: Identifiable {
    let name: String
    let value: String
    var id: String { name }
}

private struct ContentView: View {
    @State private var page: Page = .overview
    @State private var batteryTick = 0

    private let accent = Color(red: 0.72, green: 0.94, blue: 0.28)
    private let background = Color(red: 0.045, green: 0.06, blue: 0.078)
    private let card = Color(red: 0.095, green: 0.115, blue: 0.14)

    var body: some View {
        ZStack {
            background.ignoresSafeArea()
            VStack(spacing: 0) {
                header
                navigation
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 16) {
                        if page == .overview { overview }
                        else { detailPage }
                        Text("DroidInfo · Приложение показывает параметры, доступные через публичные API iOS.")
                            .font(.footnote)
                            .foregroundStyle(.white.opacity(0.42))
                            .padding(.top, 2).padding(.bottom, 22)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 18)
                    .frame(maxWidth: .infinity)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .preferredColorScheme(.dark)
        .onAppear {
            UIDevice.current.isBatteryMonitoringEnabled = true
            refreshBattery()
        }
        .onReceive(Timer.publish(every: 8, on: .main, in: .common).autoconnect()) { _ in
            batteryTick += 1
            refreshBattery()
        }
    }

    private var header: some View {
        HStack {
            HStack(spacing: 0) {
                Text("Droid").foregroundStyle(.white)
                Text("Info").foregroundStyle(accent)
            }
            .font(.system(size: 22, weight: .heavy, design: .rounded))
            Spacer()
            HStack(spacing: 7) {
                Circle().fill(accent).frame(width: 7, height: 7)
                Text("СВЕДЕНИЯ ОБ УСТРОЙСТВЕ")
                    .font(.system(size: 10, weight: .bold))
                    .tracking(0.7)
                    .foregroundStyle(.white.opacity(0.62))
            }
        }
        .padding(.horizontal, 18)
        .frame(height: 58)
        .overlay(alignment: .bottom) { Rectangle().fill(.white.opacity(0.08)).frame(height: 1) }
    }

    private var navigation: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 7) {
                ForEach(Page.allCases) { item in
                    Button { page = item } label: {
                        HStack(spacing: 7) {
                            Image(systemName: item.symbol).font(.system(size: 13, weight: .semibold))
                            Text(item.rawValue).font(.system(size: 13, weight: .semibold))
                        }
                        .foregroundStyle(page == item ? accent : .white.opacity(0.72))
                        .padding(.horizontal, 13).frame(height: 40)
                        .background(page == item ? Color.white.opacity(0.11) : .clear,
                                    in: RoundedRectangle(cornerRadius: 11))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 14)
        }
        .frame(height: 52)
    }

    private var overview: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 7) {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(accent)
                    Text("ОБЗОР УСТРОЙСТВА")
                        .foregroundStyle(accent)
                        .font(.system(size: 11, weight: .bold))
                        .tracking(1.1)
                }
                Text(marketingModelName)
                    .font(.system(size: 29, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .minimumScaleFactor(0.8)
                    .lineLimit(1)
                Text("\(hardwareIdentifier)  ·  iOS \(UIDevice.current.systemVersion)")
                    .font(.system(size: 14, weight: .medium, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.64))
                HStack(spacing: 8) {
                    badge("Экран до \(UIScreen.main.maximumFramesPerSecond) Гц")
                    badge("Масштаб \(Int(UIScreen.main.scale))×")
                }
                .padding(.top, 3)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                LinearGradient(colors: [Color(red: 0.15, green: 0.21, blue: 0.18), card],
                               startPoint: .topLeading, endPoint: .bottomTrailing),
                in: RoundedRectangle(cornerRadius: 18)
            )
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(.white.opacity(0.07), lineWidth: 1))

            section("Устройство", symbol: "iphone.gen3", specs: deviceSpecs.prefix(4).map { $0 })
            section("Система", symbol: "gearshape.2.fill", specs: systemSpecs.prefix(4).map { $0 })
            section("Экран", symbol: "rectangle.inset.filled", specs: displaySpecs.prefix(4).map { $0 })
            section("Батарея", symbol: "battery.100percent", specs: batterySpecs)
            section("Датчики", symbol: "gyroscope", specs: sensorSpecs.prefix(4).map { $0 })
        }
    }

    private func badge(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(.white.opacity(0.86))
            .padding(.horizontal, 10).padding(.vertical, 7)
            .background(.white.opacity(0.09), in: Capsule())
    }

    @ViewBuilder private var detailPage: some View {
        switch page {
        case .overview: overview
        case .device: section("Идентификация и ресурсы", symbol: "iphone.gen3", specs: deviceSpecs + processorSpecs + storageSpecs)
        case .system: section("Операционная система", symbol: "gearshape.2.fill", specs: systemSpecs + runtimeSpecs)
        case .display: section("Параметры экрана", symbol: "rectangle.inset.filled", specs: displaySpecs)
        case .battery:
            section("Аккумулятор", symbol: "battery.100percent",
                    specs: batterySpecs + [
                        Spec(name: "Состояние аккумулятора", value: "Сторонним приложениям не предоставляется"),
                        Spec(name: "Расчётная ёмкость", value: "Недоступно через публичный API")
                    ])
        case .sensors: section("Доступные датчики", symbol: "gyroscope", specs: sensorSpecs)
        }
    }

    private func section(_ title: String, symbol: String, specs: [Spec]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 9) {
                Image(systemName: symbol).font(.system(size: 16, weight: .semibold)).foregroundStyle(accent)
                Text(title).foregroundStyle(.white).font(.system(size: 16, weight: .bold))
                Spacer(minLength: 4)
                Text("\(specs.count)")
                    .foregroundStyle(.white.opacity(0.48))
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
            }
            .padding(.bottom, 8)

            ForEach(Array(specs.enumerated()), id: \.element.id) { index, spec in
                VStack(alignment: .leading, spacing: 4) {
                    Text(spec.name)
                        .foregroundStyle(.white.opacity(0.58))
                        .font(.system(size: 13, weight: .medium))
                        .fixedSize(horizontal: false, vertical: true)
                    Text(spec.value)
                        .foregroundStyle(.white.opacity(0.95))
                        .font(.system(size: 15, weight: .regular))
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.vertical, 10)
                if index < specs.count - 1 {
                    Rectangle().fill(.white.opacity(0.07)).frame(height: 1)
                }
            }
        }
        .padding(16)
        .background(card, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(.white.opacity(0.065), lineWidth: 1))
    }

    private var deviceSpecs: [Spec] { [
        Spec(name: "Производитель", value: "Apple"),
        Spec(name: "Модель", value: marketingModelName),
        Spec(name: "Идентификатор модели", value: hardwareIdentifier),
        Spec(name: "Имя устройства", value: UIDevice.current.name),
        Spec(name: "Семейство", value: UIDevice.current.model),
        Spec(name: "Архитектура", value: "\(MemoryLayout<Int>.size * 8)-bit")
    ] }

    private var processorSpecs: [Spec] { [
        Spec(name: "Логических ядер", value: "\(ProcessInfo.processInfo.activeProcessorCount) активных / \(ProcessInfo.processInfo.processorCount) всего"),
        Spec(name: "Физическая память", value: bytes(Int64(ProcessInfo.processInfo.physicalMemory))),
        Spec(name: "Модель процессора", value: "Не раскрывается публичным API iOS"),
        Spec(name: "Графический процессор", value: "Точная модель недоступна приложению")
    ] }

    private var storageSpecs: [Spec] {
        guard let values = try? FileManager.default.attributesOfFileSystem(forPath: NSHomeDirectory()),
              let total = values[.systemSize] as? NSNumber,
              let free = values[.systemFreeSize] as? NSNumber else {
            return [Spec(name: "Хранилище", value: "Недоступно")]
        }
        return [Spec(name: "Общий объём", value: bytes(total.int64Value)),
                Spec(name: "Свободно", value: bytes(free.int64Value))]
    }

    private var systemSpecs: [Spec] { [
        Spec(name: "Операционная система", value: UIDevice.current.systemName),
        Spec(name: "Версия iOS", value: UIDevice.current.systemVersion),
        Spec(name: "Сборка ОС", value: ProcessInfo.processInfo.operatingSystemVersionString),
        Spec(name: "Язык", value: Locale.current.identifier),
        Spec(name: "Часовой пояс", value: TimeZone.current.identifier),
        Spec(name: "Имя хоста", value: ProcessInfo.processInfo.hostName)
    ] }

    private var runtimeSpecs: [Spec] { [
        Spec(name: "Режим энергосбережения", value: ProcessInfo.processInfo.isLowPowerModeEnabled ? "Включён" : "Выключен"),
        Spec(name: "Термальное состояние", value: thermalState),
        Spec(name: "Среда выполнения", value: "iOS / Darwin"),
        Spec(name: "Память приложения", value: "Ограничена iOS; системный объём не раскрывается")
    ] }

    private var displaySpecs: [Spec] {
        let screen = UIScreen.main
        let bounds = screen.nativeBounds
        let points = screen.bounds
        return [
            Spec(name: "Физическое разрешение", value: "\(Int(bounds.width)) × \(Int(bounds.height)) px"),
            Spec(name: "Логическое разрешение", value: "\(Int(points.width)) × \(Int(points.height)) pt"),
            Spec(name: "Масштаб пикселей", value: String(format: "%.0f×", screen.scale)),
            Spec(name: "Частота обновления max", value: "\(screen.maximumFramesPerSecond) Гц"),
            Spec(name: "Яркость", value: "\(Int(screen.brightness * 100))%")
        ]
    }

    private var batterySpecs: [Spec] {
        _ = batteryTick
        let device = UIDevice.current
        let level = device.batteryLevel
        let charge = level < 0 ? "Не предоставляется" : "\(Int(level * 100))%"
        let state: String
        switch device.batteryState {
        case .charging: state = "Заряжается"
        case .full: state = "Полностью заряжена"
        case .unplugged: state = "Не заряжается"
        default: state = "Недоступно"
        }
        return [Spec(name: "Уровень заряда", value: charge),
                Spec(name: "Состояние", value: state),
                Spec(name: "Мониторинг", value: "Обновляется автоматически")]
    }

    private var sensorSpecs: [Spec] {
        let manager = CMMotionManager()
        return [
            Spec(name: "Акселерометр", value: manager.isAccelerometerAvailable ? "Доступен" : "Недоступен"),
            Spec(name: "Гироскоп", value: manager.isGyroAvailable ? "Доступен" : "Недоступен"),
            Spec(name: "Магнитометр", value: manager.isMagnetometerAvailable ? "Доступен" : "Недоступен"),
            Spec(name: "Слияние датчиков", value: manager.isDeviceMotionAvailable ? "Доступно" : "Недоступно"),
            Spec(name: "Барометр", value: CMAltimeter.isRelativeAltitudeAvailable() ? "Доступен" : "Недоступен"),
            Spec(name: "Шагомер", value: CMPedometer.isStepCountingAvailable() ? "Доступен (нужно разрешение)" : "Недоступен"),
            Spec(name: "Серийный номер / IMEI", value: "Не раскрываются сторонним приложениям")
        ]
    }

    private var hardwareIdentifier: String {
        var size = 0
        guard sysctlbyname("hw.machine", nil, &size, nil, 0) == 0, size > 0 else { return "iPhone" }
        var machine = [CChar](repeating: 0, count: size)
        guard sysctlbyname("hw.machine", &machine, &size, nil, 0) == 0 else { return "iPhone" }
        return String(cString: machine)
    }

    private var marketingModelName: String {
        switch hardwareIdentifier {
        case "iPhone14,2": return "iPhone 13 Pro"
        case "iPhone14,3": return "iPhone 13 Pro Max"
        case "iPhone14,4": return "iPhone 13 mini"
        case "iPhone14,5": return "iPhone 13"
        default: return UIDevice.current.localizedModel
        }
    }

    private var thermalState: String {
        switch ProcessInfo.processInfo.thermalState {
        case .nominal: return "Нормальное"
        case .fair: return "Умеренное"
        case .serious: return "Повышенное"
        case .critical: return "Критическое"
        @unknown default: return "Неизвестно"
        }
    }

    private func bytes(_ value: Int64) -> String {
        ByteCountFormatter.string(fromByteCount: value, countStyle: .file)
    }

    private func refreshBattery() {
        UIDevice.current.isBatteryMonitoringEnabled = true
    }
}
