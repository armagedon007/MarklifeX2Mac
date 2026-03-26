import SwiftUI

struct PrinterInfoView: View {
    @ObservedObject var bluetoothManager: BluetoothManager
    
    @State private var isLoading = false
    @State private var selectedShutdownTime: Int = 60
    @State private var isInitialized = false // Флаг для предотвращения отправки при инициализации
    
    let shutdownTimeOptions = [15, 20, 30, 60]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Информация о принтере")
                .font(.headline)
            
            if let device = bluetoothManager.connectedDevice {
                InfoRow(title: "Название:", value: device.name)
                
                // Статус с иконкой
                HStack {
                    Text("Статус:")
                        .foregroundColor(.secondary)
                    Spacer()
                    HStack(spacing: 6) {
                        Circle()
                            .fill(statusColor(for: device.status))
                            .frame(width: 12, height: 12)
                        Text(statusText(for: device.status))
                            .fontWeight(.medium)
                    }
                }
                
                // Все параметры показываем всегда, если нет значения - прочерк или индикатор загрузки
                InfoRowWithLoading(title: "Заряд батареи:", value: device.batteryLevel != nil ? "\(device.batteryLevel!)%" : "—", isLoading: bluetoothManager.currentLoadingParameter == "battery")
                InfoRowWithLoading(title: "Остаток бумаги:", value: device.paperLevel != nil ? "\(device.paperLevel!)%" : "—", isLoading: bluetoothManager.currentLoadingParameter == "paper")
                InfoRowWithLoading(title: "Версия прошивки:", value: device.firmwareVersion ?? "—", isLoading: bluetoothManager.currentLoadingParameter == "firmware")
                InfoRowWithLoading(title: "Серийный номер:", value: device.serialNumber ?? "—", isLoading: bluetoothManager.currentLoadingParameter == "serial")
                InfoRowWithLoading(title: "MAC адрес:", value: device.macAddress ?? "—", isLoading: bluetoothManager.currentLoadingParameter == "mac")
                
                // Время автоотключения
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
                            // Отправляем команду только если уже инициализировано
                            if isInitialized {
                                NSLog("⏱️ Picker onChange: %d -> %d (отправка команды)", selectedShutdownTime, newValue)
                                setAutoShutdownTime(minutes: newValue)
                            } else {
                                NSLog("⏱️ Picker onChange: %d -> %d (инициализация, команда НЕ отправляется)", selectedShutdownTime, newValue)
                            }
                        }
                        .onAppear {
                            // Устанавливаем значение без отправки команды
                            selectedShutdownTime = shutdown
                            // Через небольшую задержку разрешаем отправку команд
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                                isInitialized = true
                                NSLog("✅ Picker инициализирован, теперь onChange будет отправлять команды")
                            }
                        }
                    } else {
                        Text("—")
                            .fontWeight(.medium)
                    }
                }
            } else {
                Text("Принтер не подключен")
                    .foregroundColor(.secondary)
            }
            
            HStack(spacing: 12) {
                Button("Обновить информацию") {
                    loadPrinterInfo()
                }
                .disabled(isLoading || bluetoothManager.connectedDevice == nil)
                
                Button("Тест печати") {
                    testPrint()
                }
                .disabled(bluetoothManager.connectedDevice == nil)
                
                Button("Самотест") {
                    selfTest()
                }
                .disabled(bluetoothManager.connectedDevice == nil)
            }
            .padding(.top)
            
            if isLoading {
                ProgressView("Загрузка...")
                    .padding(.top)
            }
        }
        .padding()
        .onAppear {
            // Устанавливаем текущее значение из устройства
            if let minutes = bluetoothManager.connectedDevice?.autoShutdownMinutes {
                selectedShutdownTime = minutes
            }
            // Сбрасываем флаг инициализации при появлении view
            isInitialized = false
        }
    }
    
    private func loadPrinterInfo() {
        isLoading = true
        // Сбрасываем флаг инициализации перед загрузкой
        isInitialized = false
        
        bluetoothManager.requestAllPrinterInfo { success in
            DispatchQueue.main.async {
                isLoading = false
                if success {
                    // Обновляем выбранное значение
                    if let minutes = bluetoothManager.connectedDevice?.autoShutdownMinutes {
                        selectedShutdownTime = minutes
                    }
                    // Через небольшую задержку разрешаем отправку команд
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        isInitialized = true
                        NSLog("✅ Параметры загружены, Picker готов к изменениям")
                    }
                } else {
                    NSLog("❌ Ошибка загрузки информации о принтере")
                }
            }
        }
    }
    
    private func setAutoShutdownTime(minutes: Int) {
        NSLog("⏱️ Установка времени автоотключения: %d минут", minutes)
        bluetoothManager.setAutoShutdownTime(minutes: minutes) { success in
            if success {
                NSLog("✅ Время автоотключения установлено")
            } else {
                NSLog("❌ Ошибка установки времени автоотключения")
            }
        }
    }
    
    private func testPrint() {
        NSLog("🖨️ Тест минимальной печати...")
        bluetoothManager.printMinimalTest { success in
            DispatchQueue.main.async {
                if success {
                    NSLog("✅ Команда печати отправлена")
                } else {
                    NSLog("❌ Ошибка отправки команды печати")
                }
            }
        }
    }
    
    private func selfTest() {
        NSLog("🖨️ Самотест принтера...")
        bluetoothManager.printSelfTest { success in
            DispatchQueue.main.async {
                if success {
                    NSLog("✅ Команда самотеста отправлена")
                } else {
                    NSLog("❌ Ошибка отправки команды самотеста")
                }
            }
        }
    }
    
    private func printText() {
        NSLog("🖨️ Печать текста...")
        bluetoothManager.printTestText { success in
            DispatchQueue.main.async {
                if success {
                    NSLog("✅ Команда печати текста отправлена")
                } else {
                    NSLog("❌ Ошибка отправки команды печати текста")
                }
            }
        }
    }
    
    private func calculateBatteryPercentage(voltage: Int) -> Int {
        // Примерный расчет процента заряда
        // Обычно Li-ion: 4.2V (100%) -> 3.0V (0%)
        let maxVoltage = 4200 // mV
        let minVoltage = 3000 // mV
        
        if voltage >= maxVoltage {
            return 100
        } else if voltage <= minVoltage {
            return 0
        } else {
            return (voltage - minVoltage) * 100 / (maxVoltage - minVoltage)
        }
    }
    
    private func statusColor(for status: PrinterDevice.DeviceStatus) -> Color {
        switch status {
        case .connected:
            return .green
        case .connecting:
            return .orange
        case .printing:
            return .blue
        case .error:
            return .red
        case .disconnected:
            return .gray
        }
    }
    
    private func statusText(for status: PrinterDevice.DeviceStatus) -> String {
        switch status {
        case .connected:
            return "Подключен"
        case .connecting:
            return "Подключение..."
        case .printing:
            return "Печать"
        case .error:
            return "Ошибка"
        case .disconnected:
            return "Отключен"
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
            Text(value)
                .fontWeight(.medium)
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
                Text(value)
                    .fontWeight(.medium)
            }
        }
    }
}
