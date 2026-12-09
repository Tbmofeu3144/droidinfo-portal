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
    private let motion = CMMotionManager()

    var body: some View {
        ZStack {
            Color(red: 0.06, green: 0.075, blue: 0.095).ignoresSafeArea()
            VStack(spacing: 0) {
                header
                navigation
                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 14) {
                        if page == .overview { overview }
                        else { detailPage }
                        Text("DroidInfo · Данные доступны обычному приложению iOS. Защищённые системные параметры Apple не раскрывает.")
                            .font(.system(size: 10)).foregroundStyle(.white.opacity(0.38)).padding(.top, 4).padding(.bottom, 24)
                    }
                    .padding(.horizontal, 16).padding(.top, 16)
                }
            }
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
        HStack(spacing: 0) {
            HStack(spacing: 0) { Text("Droid").foregroundStyle(.white); Text("Info").foregroundStyle(Color(red: 0.71, green: 0.93, blue: 0.24)) }
            Spacer()
            HStack(spacing: 6) { Circle().fill(Color(red: 0.71, green: 0.93, blue: 0.24)).frame(width: 6, height: 6); Text("iOS · УСТРОЙСТВО").font(.system(size: 9, weight: .bold)).tracking(1).foregroundStyle(.white.opacity(0.56)) }
        }
        .font(.system(size: 19, weight: .heavy, design: .rounded))
        .padding(.horizontal, 20).frame(height: 54)
        .overlay(alignment: .bottom) { Rectangle().fill(.white.opacity(0.07)).frame(height: 1) }
    }

    private var navigation: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 7) {
                ForEach(Page.allCases) { item in
                    Button { page = item } label: {
                        HStack(spacing: 7) {
                            Image(systemName: item.symbol).font(.system(size: 12, weight: .semibold))
                            Text(item.rawValue).font(.system(size: 11, weight: .semibold))
                        }
                        .foregroundStyle(page == item ? Color(red: 0.71, green: 0.93, blue: 0.24) : .white.opacity(0.65))
                        .padding(.horizontal, 12).frame(height: 36)
                        .background(page == item ? Color.white.opacity(0.10) : .clear, in: RoundedRectangle(cornerRadius: 9))
                    }.buttonStyle(.plain)
                }
            }.padding(.horizontal, 14)
        }.frame(height: 48)
    }

    private var overview: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 5) {
                Text("ОБЗОР УСТРОЙСТВА").font(.system(size: 10, weight: .bold)).tracking(1.3).foregroundStyle(Color(red: 0.71, green: 0.93, blue: 0.24))
                Text(UIDevice.current.localizedModel).font(.system(size: 25, weight: .bold, design: .rounded)).foregroundStyle(.white)
                Text("\(hardwareIdentifier) · iOS \(UIDevice.current.systemVersion)").font(.system(size: 12)).foregroundStyle(.white.opacity(0.60))
            }
            section("Устройство", symbol: "iphone.gen3", specs: deviceSpecs.prefix(4).map{$0})
            section("Система", symbol: "gearshape.2.fill", specs: systemSpecs.prefix(4).map{$0})
            section("Экран", symbol: "rectangle.inset.filled", specs: displaySpecs.prefix(4).map{$0})
            section("Батарея", symbol: "battery.100percent", specs: batterySpecs.prefix(3).map{$0})
            section("Датчики", symbol: "gyroscope", specs: sensorSpecs.prefix(4).map{$0})
        }
    }

    @ViewBuilder private var detailPage: some View {
        switch page {
        case .overview: overview
        case .device: section("Идентификация и ресурсы", symbol: "iphone.gen3", specs: deviceSpecs + processorSpecs + storageSpecs)
        case .system: section("Операционная система", symbol: "gearshape.2.fill", specs: systemSpecs + runtimeSpecs)
        case .display: section("Параметры экрана", symbol: "rectangle.inset.filled", specs: displaySpecs)
        case .battery: section("Аккумулятор", symbol: "battery.100percent", specs: batterySpecs + [Spec(name: "Состояние аккумулятора", value: "iOS не предоставляет сторонним приложениям"), Spec(name: "Расчётная ёмкость", value: "Недоступно через публичный API")])
        case .sensors: section("Доступные датчики", symbol: "gyroscope", specs: sensorSpecs)
        }
    }

    private func section(_ title: String, symbol: String, specs: [Spec]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: symbol).foregroundStyle(Color(red: 0.71, green: 0.93, blue: 0.24))
                Text(title).foregroundStyle(.white).font(.system(size: 13, weight: .bold))
                Spacer()
                Text("\(specs.count) параметров").foregroundStyle(.white.opacity(0.36)).font(.system(size: 9))
            }.padding(.bottom, 8)
            ForEach(Array(specs.enumerated()), id: \.element.id) { index, spec in
                HStack(alignment: .top, spacing: 12) {
                    Text(spec.name).foregroundStyle(.white.opacity(0.55)).frame(maxWidth: .infinity, alignment: .leading)
                    Text(spec.value).foregroundStyle(.white.opacity(0.92)).multilineTextAlignment(.trailing).frame(maxWidth: .infinity, alignment: .trailing)
                }
                .font(.system(size: 11)).padding(.vertical, 9)
                if index < specs.count - 1 { Rectangle().fill(.white.opacity(0.065)).frame(height: 1) }
            }
        }
        .padding(14).background(Color(red: 0.105, green: 0.12, blue: 0.15), in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(.white.opacity(0.06), lineWidth: 1))
    }

    private var deviceSpecs: [Spec] { [
        Spec(name: "Производитель", value: "Apple"),
        Spec(name: "Модель", value: UIDevice.current.localizedModel),
        Spec(name: "Идентификатор", value: hardwareIdentifier),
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
              let free = values[.systemFreeSize] as? NSNumber else { return [Spec(name: "Хранилище", value: "Недоступно")] }
        return [Spec(name: "Общий объём", value: bytes(total.int64Value)), Spec(name: "Свободно", value: bytes(free.int64Value))]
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
        return [Spec(name: "Уровень заряда", value: charge), Spec(name: "Состояние", value: state), Spec(name: "Мониторинг", value: "Обновляется автоматически")]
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
        _ = batteryTick
        UIDevice.current.isBatteryMonitoringEnabled = true
    }
}


