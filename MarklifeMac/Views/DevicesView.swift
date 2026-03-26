import SwiftUI

struct DevicesView: View {
    @EnvironmentObject var appState: AppState
    @Environment(\.dismiss) var dismiss
    
    // Принудительно обновляем View при изменении списка
    @State private var refreshID = UUID()
    
    var body: some View {
        VStack(spacing: 0) {
            // Заголовок
            HStack {
                Text("Устройства")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                
                Spacer()
                
                Button {
                    NSLog("🔵 Кнопка Сканировать нажата")
                    appState.bluetoothManager.startScanning()
                    // Принудительно обновляем View через 1 секунду
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                        refreshID = UUID()
                    }
                } label: {
                    SwiftUI.Label(appState.bluetoothManager.isScanning ? "Сканирование..." : "Сканировать", systemImage: "arrow.clockwise")
                }
                .disabled(appState.bluetoothManager.isScanning || 
                         (appState.bluetoothManager.bluetoothState != .poweredOn && 
                          appState.bluetoothManager.bluetoothState != .unknown))
                
                Button("Закрыть") {
                    // Отменяем запрос параметров при закрытии окна
                    appState.bluetoothManager.cancelParameterRequest()
                    dismiss()
                }
            }
            .padding()
            
            Divider()
            
            // Статус Bluetooth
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
                // Список устройств
                List {
                    if let connectedDevice = appState.bluetoothManager.connectedDevice {
                        Section("Подключено") {
                            DeviceRow(device: connectedDevice, isConnected: true) {
                                appState.bluetoothManager.disconnect()
                            }
                            
                            // Информация о подключенном принтере
                            PrinterInfoView(bluetoothManager: appState.bluetoothManager)
                                .padding(.vertical, 8)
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
                .id(refreshID) // Принудительно перерисовываем список
            }
        }
        .frame(minWidth: 600, minHeight: 700)
        .onAppear {
            NSLog("🔵 DevicesView появился на экране")
            // Автоподключение уже запущено в AppState.init()
        }
        .onReceive(appState.bluetoothManager.$discoveredDevices) { devices in
            NSLog("🔄 Список устройств изменился: %d устройств", devices.count)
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
            
            // Статус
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
        case .connected:
            return "Подключено"
        case .connecting:
            return "Подключение..."
        case .disconnected:
            return "Отключено"
        case .printing:
            return "Печать"
        case .error:
            return "Ошибка"
        }
    }
    
    private var connectionIcon: String {
        switch device.connectionType {
        case .bluetooth:
            return "antenna.radiowaves.left.and.right"
        case .usb:
            return "cable.connector"
        case .wifi, .network:
            return "wifi"
        }
    }
    
    private func batteryIcon(level: Int) -> String {
        switch level {
        case 0..<25:
            return "battery.25"
        case 25..<50:
            return "battery.50"
        case 50..<75:
            return "battery.75"
        default:
            return "battery.100"
        }
    }
    
    private var statusColor: Color {
        switch device.status {
        case .connected:
            return .green
        case .connecting:
            return .yellow
        case .disconnected:
            return .gray
        case .printing:
            return .blue
        case .error:
            return .red
        }
    }
}

#Preview {
    DevicesView()
        .environmentObject(AppState())
}
