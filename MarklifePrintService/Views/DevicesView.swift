import SwiftUI

struct DevicesView: View {
    @EnvironmentObject var appState: AppState
    
    @State private var refreshID = UUID()
    
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Устройства")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                
                Spacer()
                
                Button {
                    appState.bluetoothManager.startScanning()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                        refreshID = UUID()
                    }
                } label: {
                    SwiftUI.Label(appState.bluetoothManager.isScanning ? "Сканирование..." : "Сканировать", systemImage: "arrow.clockwise")
                }
                .disabled(appState.bluetoothManager.isScanning || 
                         (appState.bluetoothManager.bluetoothState != .poweredOn && 
                          appState.bluetoothManager.bluetoothState != .unknown))
            }
            .padding()
            
            Divider()
            
            if appState.bluetoothManager.bluetoothState != .poweredOn && 
               appState.bluetoothManager.bluetoothState != .unknown {
                VStack(spacing: 16) {
                    Image(systemName: "antenna.radiowaves.left.and.right.slash")
                        .font(.system(size: 48))
                        .foregroundColor(.secondary)
                    
                    Text(bluetoothStatusMessage)
                        .foregroundColor(.secondary)
                    
                    if appState.bluetoothManager.bluetoothState == .poweredOff {
                        Button("Открыть настройки системы") {
                            NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Bluetooth")!)
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    if let connectedDevice = appState.bluetoothManager.connectedDevice {
                        Section("Подключено") {
                            DeviceRow(device: connectedDevice, isConnected: true) {
                                appState.bluetoothManager.disconnect()
                            }
                            
                            PrinterInfoView(bluetoothManager: appState.bluetoothManager)
                                .listRowInsets(EdgeInsets())
                        }
                    }
                    
                    Section("Доступные устройства (\(appState.bluetoothManager.discoveredDevices.count))") {
                        if appState.bluetoothManager.discoveredDevices.isEmpty && !appState.bluetoothManager.isScanning {
                            Text("Устройства не найдены. Нажмите Сканировать.")
                                .foregroundColor(.secondary)
                                .padding()
                        } else {
                            ForEach(appState.bluetoothManager.discoveredDevices.filter { $0.status != .connected }) { device in
                                DeviceRow(device: device, isConnected: false) {
                                    appState.bluetoothManager.connect(to: device)
                                }
                            }
                        }
                    }
                }
                .id(refreshID)
            }
        }
        .frame(minWidth: 600, minHeight: 700)
        .onAppear {
            // Сканирование всегда автоматическое
            if appState.bluetoothManager.connectedDevice == nil {
                appState.bluetoothManager.startScanning()
            }
        }
        .onReceive(appState.bluetoothManager.$discoveredDevices) { _ in
            refreshID = UUID()
        }
    }
    
    private var bluetoothStatusMessage: String {
        switch appState.bluetoothManager.bluetoothState {
        case .poweredOff:
            return "Bluetooth выключен. Включите его в настройках системы."
        case .unauthorized:
            return "Нет доступа к Bluetooth. Предоставьте разрешение в настройках системы."
        case .unsupported:
            return "Bluetooth не поддерживается на этом устройстве."
        default:
            return "Bluetooth недоступен."
        }
    }
}

struct DeviceRow: View {
    let device: PrinterDevice
    let isConnected: Bool
    let action: () -> Void
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(device.name)
                    .font(.headline)
                
                HStack(spacing: 8) {
                    SwiftUI.Label(device.connectionType.rawValue.capitalized, systemImage: connectionIcon)
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    if let battery = device.batteryLevel {
                        SwiftUI.Label("\(battery)%", systemImage: batteryIcon(level: battery))
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            }
            
            Spacer()
            
            HStack(spacing: 8) {
                Circle()
                    .fill(statusColor)
                    .frame(width: 8, height: 8)
                
                Text(statusText)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Button {
                action()
            } label: {
                Text(isConnected ? "Отключить" : "Подключить")
            }
            .buttonStyle(.borderedProminent)
            .disabled(device.status == .connecting)
        }
        .padding(.vertical, 8)
    }
    
    private var statusText: String {
        switch device.status {
        case .connected: return "Подключено"
        case .connecting: return "Подключение..."
        case .disconnected: return "Отключено"
        case .printing: return "Печать"
        case .error: return "Ошибка"
        }
    }
    
    private var connectionIcon: String {
        switch device.connectionType {
        case .bluetooth: return "antenna.radiowaves.left.and.right"
        case .usb: return "cable.connector"
        case .wifi, .network: return "wifi"
        }
    }
    
    private func batteryIcon(level: Int) -> String {
        switch level {
        case 0..<25: return "battery.25"
        case 25..<50: return "battery.50"
        case 50..<75: return "battery.75"
        default: return "battery.100"
        }
    }
    
    private var statusColor: Color {
        switch device.status {
        case .connected: return .green
        case .connecting: return .yellow
        case .disconnected: return .gray
        case .printing: return .blue
        case .error: return .red
        }
    }
}

struct PrinterInfoView: View {
    @ObservedObject var bluetoothManager: BluetoothManager
    
    @State private var isLoading = false
    @State private var selectedShutdownTime: Int = 60
    @State private var isInitialized = false
    
    let shutdownTimeOptions = [15, 20, 30, 60]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Информация о принтере")
                .font(.headline)
            
            if let device = bluetoothManager.connectedDevice {
                InfoRowWithLoading(title: "Заряд батареи:", value: device.batteryLevel != nil ? "\(device.batteryLevel!)%" : "—", isLoading: bluetoothManager.currentLoadingParameter == "battery")
                InfoRowWithLoading(title: "Остаток бумаги:", value: device.paperLevel != nil ? "\(device.paperLevel!)%" : "—", isLoading: bluetoothManager.currentLoadingParameter == "paper")
                
                if bluetoothManager.currentLoadingParameter == "firmware" {
                    InfoRowWithLoading(title: "Версия прошивки:", value: device.firmwareVersion ?? "—", isLoading: true)
                } else {
                    InfoRowWithCopyable(title: "Версия прошивки:", value: device.firmwareVersion ?? "—")
                }
                
                if bluetoothManager.currentLoadingParameter == "serial" {
                    InfoRowWithLoading(title: "Серийный номер:", value: device.serialNumber ?? "—", isLoading: true)
                } else {
                    InfoRowWithCopyable(title: "Серийный номер:", value: device.serialNumber ?? "—")
                }
                
                if bluetoothManager.currentLoadingParameter == "mac" {
                    InfoRowWithLoading(title: "MAC адрес:", value: device.macAddress ?? "—", isLoading: true)
                } else {
                    InfoRowWithCopyable(title: "MAC адрес:", value: device.macAddress ?? "—")
                }
                
                HStack {
                    Text("Автоотключение:")
                        .foregroundColor(.secondary)
                    Spacer()
                    if bluetoothManager.currentLoadingParameter == "shutdown" {
                        HStack {
                            Spacer()
                            ProgressView()
                                .scaleEffect(0.7)
                                .frame(width: 20, height: 20)
                        }
                        .frame(width: 120)
                    } else if let shutdown = device.autoShutdownMinutes {
                        Picker("", selection: $selectedShutdownTime) {
                            ForEach(shutdownTimeOptions, id: \.self) { minutes in
                                Text("\(minutes) мин").tag(minutes)
                            }
                        }
                        .frame(width: 120)
                        .onChange(of: selectedShutdownTime) { newValue in
                            if isInitialized {
                                bluetoothManager.setAutoShutdownTime(minutes: newValue) { _ in }
                            }
                        }
                        .onAppear {
                            selectedShutdownTime = shutdown
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                                isInitialized = true
                            }
                        }
                    } else {
                        Text("—").fontWeight(.medium)
                    }
                }
            } else {
                Text("Принтер не подключен").foregroundColor(.secondary)
            }
            
            HStack(spacing: 12) {
                Button("Обновить информацию") {
                    loadPrinterInfo()
                }
                .disabled(isLoading || bluetoothManager.connectedDevice == nil)
                
                Spacer()
                
                Toggle("Автоподключение", isOn: $bluetoothManager.autoReconnectEnabled)
                    .toggleStyle(.switch)
            }
            .padding(.top)
            
            if isLoading {
                ProgressView("Загрузка...").padding(.top)
            }
        }
        .padding()
        .onAppear {
            if let minutes = bluetoothManager.connectedDevice?.autoShutdownMinutes {
                selectedShutdownTime = minutes
            }
            isInitialized = false
        }
    }
    
    private func loadPrinterInfo() {
        isLoading = true
        isInitialized = false
        
        bluetoothManager.requestAllPrinterInfo { success in
            DispatchQueue.main.async {
                isLoading = false
                if success {
                    if let minutes = bluetoothManager.connectedDevice?.autoShutdownMinutes {
                        selectedShutdownTime = minutes
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        isInitialized = true
                    }
                }
            }
        }
    }
    
    private func statusColor(for status: PrinterDevice.DeviceStatus) -> Color {
        switch status {
        case .connected: return .green
        case .connecting: return .orange
        case .printing: return .blue
        case .error: return .red
        case .disconnected: return .gray
        }
    }
    
    private func statusText(for status: PrinterDevice.DeviceStatus) -> String {
        switch status {
        case .connected: return "Подключен"
        case .connecting: return "Подключение..."
        case .printing: return "Печать"
        case .error: return "Ошибка"
        case .disconnected: return "Отключен"
        }
    }
}

struct InfoRow: View {
    let title: String
    let value: String
    
    var body: some View {
        HStack {
            Text(title)
                .foregroundColor(.secondary)
            Spacer()
            Text(value).fontWeight(.medium)
        }
    }
}

struct InfoRowWithLoading: View {
    let title: String
    let value: String
    let isLoading: Bool
    
    var body: some View {
        HStack {
            Text(title)
                .foregroundColor(.secondary)
            Spacer()
            if isLoading {
                ProgressView()
                    .scaleEffect(0.7)
                    .frame(width: 20, height: 20)
            } else {
                Text(value).fontWeight(.medium)
            }
        }
    }
}

struct InfoRowWithCopyable: View {
    let title: String
    let value: String
    
    var body: some View {
        HStack {
            Text(title)
                .foregroundColor(.secondary)
            Spacer()
            HStack(spacing: 4) {
                Text(value).fontWeight(.medium)
                Button(action: {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(value, forType: .string)
                }) {
                    Image(systemName: "doc.on.doc").font(.caption)
                }
                .buttonStyle(.plain)
            }
        }
    }
}
