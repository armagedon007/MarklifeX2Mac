import SwiftUI

struct SettingsView: View {
    @AppStorage("printerDensity") private var printerDensity = 3
    @AppStorage("autoConnect") private var autoConnect = false
    @AppStorage("printQuality") private var printQuality = "normal"
    
    var body: some View {
        NavigationStack {
            Form {
                // Настройки подключения
                Section("Подключение") {
                    Toggle("Автоматическое подключение", isOn: $autoConnect)
                        .help("Автоматически подключаться к последнему принтеру")
                }
                
                // Настройки печати
                Section("Настройки печати") {
                    Picker("Плотность печати", selection: $printerDensity) {
                        Text("Низкая (1)").tag(1)
                        Text("Средняя (2)").tag(2)
                        Text("Нормальная (3)").tag(3)
                        Text("Высокая (4)").tag(4)
                        Text("Максимальная (5)").tag(5)
                    }
                    
                    Picker("Качество", selection: $printQuality) {
                        Text("Черновик").tag("draft")
                        Text("Нормальное").tag("normal")
                        Text("Высокое").tag("high")
                    }
                }
                
                // Настройки подключения
                Section("Подключение") {
                    Toggle("Автоматическое подключение", isOn: $autoConnect)
                        .help("Автоматически подключаться к последнему принтеру")
                }
                
                // О программе
                Section("О программе") {
                    HStack {
                        Text("Версия")
                        Spacer()
                        Text("1.0.0")
                            .foregroundColor(.secondary)
                    }
                    
                    HStack {
                        Text("Сборка")
                        Spacer()
                        Text("2024.03.19")
                            .foregroundColor(.secondary)
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("Настройки")
        }
    }
}

#Preview {
    SettingsView()
}
