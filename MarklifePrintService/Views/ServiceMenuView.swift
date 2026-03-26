import SwiftUI

struct ServiceMenuView: View {
    @StateObject private var appState = AppState.shared
    @State private var showDevices = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Заголовок
            HStack {
                Image(systemName: "printer.fill")
                    .font(.title2)
                Text("Marklife Print Service")
                    .font(.headline)
                Spacer()
            }
            .padding()
            .background(Color(NSColor.controlBackgroundColor))
            
            Divider()
            
            // Статус подключения
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Circle()
                        .fill(appState.isConnected ? Color.green : Color.gray)
                        .frame(width: 12, height: 12)
                    
                    Text(appState.isConnected ? "Подключен" : "Не подключен")
                        .font(.subheadline)
                    
                    Spacer()
                    
                    if appState.isConnected {
                        Text(appState.connectedDevice?.name ?? "")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                if appState.isConnected, let device = appState.connectedDevice {
                    VStack(alignment: .leading, spacing: 6) {
                        InfoRow(title: "Батарея", value: "\(device.batteryLevel)%")
                        InfoRow(title: "Бумага", value: "\(device.paperLevel)%")
                        InfoRow(title: "Версия", value: device.firmwareVersion ?? "N/A")
                    }
                    .font(.caption)
                }
            }
            .padding()
            
            Divider()
            
            // Кнопки управления
            VStack(spacing: 8) {
                if appState.isConnected {
                    Button(action: {
                        appState.bluetoothManager.disconnect()
                    }) {
                        HStack {
                            Image(systemName: "xmark.circle")
                            Text("Отключить")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                } else {
                    Button(action: {
                        showDevices = true
                    }) {
                        HStack {
                            Image(systemName: "magnifyingglass")
                            Text("Найти принтер")
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                }
                
                Button(action: {
                    NSApp.terminate(nil)
                }) {
                    HStack {
                        Image(systemName: "power")
                        Text("Выйти")
                    }
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
            .padding()
        }
        .frame(width: 400, height: 500)
        .sheet(isPresented: $showDevices) {
            DevicesView()
                .environmentObject(appState)
        }
    }
}

