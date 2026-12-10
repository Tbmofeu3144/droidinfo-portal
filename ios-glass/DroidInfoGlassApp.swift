import SwiftUI
import UIKit
import CoreMotion
import Darwin

@main
struct DroidInfoGlassApp: App {
    var body: some Scene {
        WindowGroup { GlassHomeView() }
    }
}

private enum GlassPage: String, CaseIterable, Identifiable {
    case overview = "Обзор"
    case device = "Устройство"
    case system = "Система"
    case display = "Экран"
    case battery = "Батарея"
    case sensors = "Датчики"

    var id: String { rawValue }
    var symbol: String {
        switch self {
        case .overview: "square.grid.2x2.fill"
        case .device: "iphone.gen3"
        case .system: "gearshape.2.fill"
        case .display: "rectangle.inset.filled"
        case .battery: "battery.100percent"
        case .sensors: "gyroscope"
        }
    }
}

private struct GlassSpec: Identifiable {
    let name: String
    let value: String
    var id: String { name }
}

private struct GlassHomeView: View {
    @State private var page: GlassPage = .overview
    @State private var refresh = 0

    private let accent = Color(red: 0.75, green: 0.95, blue: 0.55)
    private let cyan = Color(red: 0.48, green: 0.83, blue: 1.0)

    var body: some View {
        ZStack {
            background
            VStack(spacing: 0) {
                header
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 18) {
                        hero
                        if page == .overview {
                            overview
                        } else {
                            detail
                        }
                        Text("DroidInfo Glass · Параметры, доступные через публичные API iOS")
                            .font(.footnote)
                            .foregroundStyle(.white.opacity(0.48))
                            .padding(.horizontal, 4)
                            .padding(.top, 4)
                            .padding(.bottom, 24)
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, 18)
                    .frame(maxWidth: .infinity)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                tabBar
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .preferredColorScheme(.dark)
        .onAppear { UIDevice.current.isBatteryMonitoringEnabled = true }
        .onReceive(Timer.publish(every: 8, on: .main, in: .common).autoconnect()) { _ in
            refresh += 1
        }
    }

    private var background: some View {
        ZStack {
            Color(red: 0.035, green: 0.055, blue: 0.09)
            Circle()
                .fill(Color(red: 0.16, green: 0.38, blue: 0.63).opacity(0.62))
                .frame(width: 300, height: 300)
                .blur(radius: 100)
                .offset(x: 150, y: -300)
            Circle()
                .fill(Color(red: 0.37, green: 0.25, blue: 0.65).opacity(0.52))
                .frame(width: 270, height: 270)
                .blur(radius: 100)
                .offset(x: -155, y: 80)
            Circle()
                .fill(Color(red: 0.19, green: 0.55, blue: 0.49).opacity(0.35))
                .frame(width: 250, height: 250)
                .blur(radius: 100)
                .offset(x: 135, y: 440)
        }
        .ignoresSafeArea()
    }

    private var header: some View {
        HStack(spacing: 12) {
            Image(systemName: "sparkle")
                .font(.system(size: 19, weight: .semibold))
                .foregroundStyle(accent)
                .frame(width: 42, height: 42)
                .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 15))
            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 0) {
                    Text("Droid").foregroundStyle(.white)
                    Text("Info").foregroundStyle(accent)
                }
                .font(.system(size: 20, weight: .bold, design: .rounded))
                Text("LIQUID GLASS")
                    .font(.system(size: 9, weight: .bold))
                    .tracking(1.7)
                    .foregroundStyle(.white.opacity(0.55))
            }
            Spacer()
            Image(systemName: "checkmark")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(accent)
                .frame(width: 34, height: 34)
                .glassEffect(.regular, in: Circle())
                .accessibilityLabel("Устройство активно")
        }
        .padding(.horizontal, 18)
        .padding(.top, 6)
        .padding(.bottom, 12)
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("СВЕДЕНИЯ ОБ УСТРОЙСТВЕ")
                        .font(.system(size: 10, weight: .bold))
                        .tracking(1.3)
                        .foregroundStyle(accent)
                    Text(modelName)
                        .font(.system(size: 27, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.76)
                    Text("\(hardwareIdentifier)  ·  iOS \(UIDevice.current.systemVersion)")
                        .font(.system(size: 12, weight: .medium, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.66))
                }
                Spacer(minLength: 0)
                Image(systemName: "iphone.gen3")
                    .font(.system(size: 31, weight: .light))
                    .foregroundStyle(.white.opacity(0.88))
                    .padding(.top, 12)
            }
            HStack(spacing: 10) {
                summaryPill("Экран", value: "\(Int(UIScreen.main.nativeBounds.width)) × \(Int(UIScreen.main.nativeBounds.height))")
                summaryPill("Частота", value: "до \(UIScreen.main.maximumFramesPerSecond) Гц")
            }
        }
        .padding(19)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 25))
        .overlay {
            RoundedRectangle(cornerRadius: 25)
                .stroke(
                    LinearGradient(colors: [.white.opacity(0.55), .white.opacity(0.08), cyan.opacity(0.2)],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    lineWidth: 1
                )
                .allowsHitTesting(false)
        }
    }

    private func summaryPill(_ title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title.uppercased())
                .font(.system(size: 9, weight: .bold))
                .tracking(0.9)
                .foregroundStyle(.white.opacity(0.55))
            Text(value)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 15))
    }

    private var overview: some View {
        VStack(spacing: 13) {
            glassSection("Устройство", symbol: "iphone.gen3", specs: Array(deviceSpecs.prefix(4)))
            glassSection("Система", symbol: "gearshape.2.fill", specs: Array(systemSpecs.prefix(4)))
            glassSection("Экран", symbol: "rectangle.inset.filled", specs: Array(displaySpecs.prefix(4)))
            glassSection("Батарея", symbol: "battery.100percent", specs: batterySpecs)
            glassSection("Датчики", symbol: "gyroscope", specs: Array(sensorSpecs.prefix(4)))
        }
    }

    @ViewBuilder private var detail: some View {
        switch page {
        case .overview: overview
        case .device:
            glassSection("Идентификация и ресурсы", symbol: "iphone.gen3",
                         specs: deviceSpecs + processorSpecs + storageSpecs)
        case .system:
            glassSection("Операционная система", symbol: "gearshape.2.fill",
                         specs: systemSpecs + runtimeSpecs)
        case .display:
            glassSection("Экран", symbol: "rectangle.inset.filled", specs: displaySpecs)
        case .battery:
            glassSection("Аккумулятор", symbol: "battery.100percent",
                         specs: batterySpecs + [
                            GlassSpec(name: "Состояние аккумулятора", value: "Не выдаётся сторонним приложениям"),
                            GlassSpec(name: "Расчётная ёмкость", value: "Недоступно через публичный API")
                         ])
        case .sensors:
            glassSection("Доступные датчики", symbol: "gyroscope", specs: sensorSpecs)
        }
    }

    private func glassSection(_ title: String, symbol: String, specs: [GlassSpec]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 9) {
                Image(systemName: symbol)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(accent)
                Text(title)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white)
                Spacer()
                Text(String(format: "%02d", specs.count))
                    .font(.system(size: 12, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.52))
            }
            .padding(.bottom, 7)

            ForEach(Array(specs.enumerated()), id: \.element.id) { index, spec in
                HStack(alignment: .top, spacing: 12) {
                    Text(spec.name)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.white.opacity(0.58))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(spec.value)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.white.opacity(0.94))
                        .multilineTextAlignment(.trailing)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.vertical, 9)
                if index < specs.count - 1 {
                    Rectangle().fill(.white.opacity(0.1)).frame(height: 0.5)
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 21))
        .overlay {
            RoundedRectangle(cornerRadius: 21)
                .stroke(.white.opacity(0.17), lineWidth: 0.7)
                .allowsHitTesting(false)
        }
    }

    private var tabBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                ForEach(GlassPage.allCases) { item in
                    Button {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.78)) { page = item }
                    } label: {
                        VStack(spacing: 4) {
                            Image(systemName: item.symbol).font(.system(size: 15, weight: .semibold))
                            Text(item.rawValue).font(.system(size: 10, weight: .semibold))
                        }
                        .foregroundStyle(page == item ? accent : .white.opacity(0.72))
                        .frame(minWidth: 55, minHeight: 47)
                        .padding(.horizontal, 2)
                        .background {
                            if page == item {
                                Capsule().fill(.white.opacity(0.13))
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(page == item ? .isSelected : [])
                }
            }
            .padding(6)
            .glassEffect(.regular, in: Capsule())
            .overlay(Capsule().stroke(.white.opacity(0.23), lineWidth: 0.8))
            .padding(.horizontal, 14)
            .padding(.top, 8)
            .padding(.bottom, 6)
        }
        .contentMargins(.horizontal, 0)
    }

    private var deviceSpecs: [GlassSpec] { [
        GlassSpec(name: "Производитель", value: "Apple"),
        GlassSpec(name: "Модель", value: modelName),
        GlassSpec(name: "Идентификатор модели", value: hardwareIdentifier),
        GlassSpec(name: "Имя устройства", value: UIDevice.current.name),
        GlassSpec(name: "Семейство", value: UIDevice.current.model),
        GlassSpec(name: "Архитектура", value: "\(MemoryLayout<Int>.size * 8)-bit")
    ] }

    private var processorSpecs: [GlassSpec] { [
        GlassSpec(name: "Логических ядер", value: "\(ProcessInfo.processInfo.activeProcessorCount) активных / \(ProcessInfo.processInfo.processorCount) всего"),
        GlassSpec(name: "Физическая память", value: bytes(Int64(ProcessInfo.processInfo.physicalMemory))),
        GlassSpec(name: "Модель процессора", value: "Не раскрывается публичным API iOS"),
        GlassSpec(name: "Графический процессор", value: "Точная модель недоступна приложению")
    ] }

    private var storageSpecs: [GlassSpec] {
        guard let values = try? FileManager.default.attributesOfFileSystem(forPath: NSHomeDirectory()),
              let total = values[.systemSize] as? NSNumber,
              let free = values[.systemFreeSize] as? NSNumber else {
            return [GlassSpec(name: "Хранилище", value: "Недоступно")]
        }
        return [GlassSpec(name: "Общий объём", value: bytes(total.int64Value)),
                GlassSpec(name: "Свободно", value: bytes(free.int64Value))]
    }

    private var systemSpecs: [GlassSpec] { [
        GlassSpec(name: "Операционная система", value: UIDevice.current.systemName),
        GlassSpec(name: "Версия iOS", value: UIDevice.current.systemVersion),
        GlassSpec(name: "Сборка ОС", value: ProcessInfo.processInfo.operatingSystemVersionString),
        GlassSpec(name: "Язык", value: Locale.current.identifier),
        GlassSpec(name: "Часовой пояс", value: TimeZone.current.identifier),
        GlassSpec(name: "Имя хоста", value: ProcessInfo.processInfo.hostName)
    ] }

    private var runtimeSpecs: [GlassSpec] { [
        GlassSpec(name: "Режим энергосбережения", value: ProcessInfo.processInfo.isLowPowerModeEnabled ? "Включён" : "Выключен"),
        GlassSpec(name: "Термальное состояние", value: thermalState),
        GlassSpec(name: "Среда выполнения", value: "iOS / Darwin"),
        GlassSpec(name: "Память приложения", value: "Ограничена iOS; системный объём не раскрывается")
    ] }

    private var displaySpecs: [GlassSpec] {
        let screen = UIScreen.main
        let native = screen.nativeBounds
        let points = screen.bounds
        return [
            GlassSpec(name: "Физическое разрешение", value: "\(Int(native.width)) × \(Int(native.height)) px"),
            GlassSpec(name: "Логическое разрешение", value: "\(Int(points.width)) × \(Int(points.height)) pt"),
            GlassSpec(name: "Масштаб пикселей", value: String(format: "%.0f×", screen.scale)),
            GlassSpec(name: "Максимальная частота", value: "\(screen.maximumFramesPerSecond) Гц"),
            GlassSpec(name: "Яркость", value: "\(Int(screen.brightness * 100))%")
        ]
    }

    private var batterySpecs: [GlassSpec] {
        _ = refresh
        let device = UIDevice.current
        let charge = device.batteryLevel < 0 ? "Не предоставляется" : "\(Int(device.batteryLevel * 100))%"
        let state: String
        switch device.batteryState {
        case .charging: state = "Заряжается"
        case .full: state = "Полностью заряжена"
        case .unplugged: state = "Не заряжается"
        default: state = "Недоступно"
        }
        return [GlassSpec(name: "Уровень заряда", value: charge),
                GlassSpec(name: "Состояние", value: state),
                GlassSpec(name: "Мониторинг", value: "Обновляется автоматически")]
    }

    private var sensorSpecs: [GlassSpec] {
        let motion = CMMotionManager()
        return [
            GlassSpec(name: "Акселерометр", value: motion.isAccelerometerAvailable ? "Доступен" : "Недоступен"),
            GlassSpec(name: "Гироскоп", value: motion.isGyroAvailable ? "Доступен" : "Недоступен"),
            GlassSpec(name: "Магнитометр", value: motion.isMagnetometerAvailable ? "Доступен" : "Недоступен"),
            GlassSpec(name: "Слияние датчиков", value: motion.isDeviceMotionAvailable ? "Доступно" : "Недоступно"),
            GlassSpec(name: "Барометр", value: CMAltimeter.isRelativeAltitudeAvailable() ? "Доступен" : "Недоступен"),
            GlassSpec(name: "Шагомер", value: CMPedometer.isStepCountingAvailable() ? "Доступен (нужно разрешение)" : "Недоступен"),
            GlassSpec(name: "Серийный номер / IMEI", value: "Не раскрываются сторонним приложениям")
        ]
    }

    private var hardwareIdentifier: String {
        var size = 0
        guard sysctlbyname("hw.machine", nil, &size, nil, 0) == 0, size > 0 else { return "iPhone" }
        var machine = [CChar](repeating: 0, count: size)
        guard sysctlbyname("hw.machine", &machine, &size, nil, 0) == 0 else { return "iPhone" }
        return String(cString: machine)
    }

    private var modelName: String {
        switch hardwareIdentifier {
        case "iPhone14,2": "iPhone 13 Pro"
        case "iPhone14,3": "iPhone 13 Pro Max"
        case "iPhone14,4": "iPhone 13 mini"
        case "iPhone14,5": "iPhone 13"
        default: UIDevice.current.localizedModel
        }
    }

    private var thermalState: String {
        switch ProcessInfo.processInfo.thermalState {
        case .nominal: "Нормальное"
        case .fair: "Умеренное"
        case .serious: "Повышенное"
        case .critical: "Критическое"
        @unknown default: "Неизвестно"
        }
    }

    private func bytes(_ value: Int64) -> String {
        ByteCountFormatter.string(fromByteCount: value, countStyle: .file)
    }
}
