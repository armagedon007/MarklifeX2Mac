import SwiftUI

struct SystemPrinterView: View {
    @State private var printerStatus = "Проверка..."
    @State private var printerOptions: [String] = []
    @State private var queueJobs: [String] = []
    @State private var isRefreshing = false
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Системный принтер")
                .font(.title)
            
            // Статус принтера
            GroupBox {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Image(systemName: "printer")
                        Text("Статус")
                            .font(.headline)
                    }
                    
                    Text(printerStatus)
                        .font(.system(.body, design: .monospaced))
                        .frame(maxWidth: .infinity, alignment: .leading)
                    
                    HStack {
                        Button("Обновить") {
                            refreshStatus()
                        }
                        
                        Button("Открыть очередь") {
                            openPrintQueue()
                        }
                        
                        Button("Тестовая печать") {
                            testPrint()
                        }
                    }
                }
                .padding()
            }
            
            // Параметры принтера
            GroupBox {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Image(systemName: "gearshape")
                        Text("Параметры")
                            .font(.headline)
                    }
                    
                    ScrollView {
                        VStack(alignment: .leading, spacing: 5) {
                            if printerOptions.isEmpty {
                                Text("Загрузка параметров...")
                                    .foregroundColor(.secondary)
                            } else {
                                ForEach(printerOptions, id: \.self) { option in
                                    Text(option)
                                        .font(.system(.caption, design: .monospaced))
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(height: 150)
                }
                .padding()
            }
            
            // Очередь печати
            GroupBox {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Image(systemName: "list.bullet")
                        Text("Очередь печати")
                            .font(.headline)
                    }
                    
                    ScrollView {
                        VStack(alignment: .leading, spacing: 5) {
                            if queueJobs.isEmpty {
                                Text("Очередь пуста")
                                    .foregroundColor(.secondary)
                            } else {
                                ForEach(queueJobs, id: \.self) { job in
                                    Text(job)
                                        .font(.system(.caption, design: .monospaced))
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(height: 100)
                }
                .padding()
            }
            
            // Логи
            GroupBox {
                VStack(spacing: 10) {
                    HStack {
                        Image(systemName: "doc.text")
                        Text("Логи")
                            .font(.headline)
                    }
                    
                    Button("Открыть лог фильтра") {
                        openLog("/tmp/marklife-filter.log")
                    }
                    
                    Button("Открыть лог backend") {
                        openLog("/tmp/marklife-ble-backend.log")
                    }
                    
                    Button("Открыть лог CUPS") {
                        openLog("/var/log/cups/error_log")
                    }
                }
                .padding()
            }
            
            Spacer()
        }
        .padding()
        .frame(width: 600, height: 700)
        .onAppear {
            refreshStatus()
        }
    }
    
    private func refreshStatus() {
        isRefreshing = true
        
        // Проверяем статус принтера
        let statusTask = Process()
        statusTask.launchPath = "/usr/bin/lpstat"
        statusTask.arguments = ["-p", "MarklifeX2", "-l"]
        
        let statusPipe = Pipe()
        statusTask.standardOutput = statusPipe
        statusTask.standardError = statusPipe
        
        statusTask.launch()
        statusTask.waitUntilExit()
        
        let statusData = statusPipe.fileHandleForReading.readDataToEndOfFile()
        if let output = String(data: statusData, encoding: .utf8) {
            printerStatus = output.isEmpty ? "Принтер не найден" : output
        }
        
        // Получаем параметры принтера
        let optionsTask = Process()
        optionsTask.launchPath = "/usr/bin/lpoptions"
        optionsTask.arguments = ["-p", "MarklifeX2", "-l"]
        
        let optionsPipe = Pipe()
        optionsTask.standardOutput = optionsPipe
        
        optionsTask.launch()
        optionsTask.waitUntilExit()
        
        let optionsData = optionsPipe.fileHandleForReading.readDataToEndOfFile()
        if let output = String(data: optionsData, encoding: .utf8) {
            printerOptions = output.split(separator: "\n").map(String.init)
        }
        
        // Получаем очередь печати
        let queueTask = Process()
        queueTask.launchPath = "/usr/bin/lpq"
        queueTask.arguments = ["-P", "MarklifeX2"]
        
        let queuePipe = Pipe()
        queueTask.standardOutput = queuePipe
        
        queueTask.launch()
        queueTask.waitUntilExit()
        
        let queueData = queuePipe.fileHandleForReading.readDataToEndOfFile()
        if let output = String(data: queueData, encoding: .utf8) {
            queueJobs = output.split(separator: "\n").map(String.init)
        }
        
        isRefreshing = false
    }
    
    private func openPrintQueue() {
        let task = Process()
        task.launchPath = "/usr/bin/open"
        task.arguments = ["-a", "System Preferences", "/System/Library/PreferencePanes/PrintAndScan.prefPane"]
        task.launch()
    }
    
    private func testPrint() {
        let task = Process()
        task.launchPath = "/bin/bash"
        task.arguments = ["-c", "echo 'Test Print from MarklifeMac' | lp -d MarklifeX2"]
        
        task.launch()
        task.waitUntilExit()
        
        if task.terminationStatus == 0 {
            printerStatus = "✅ Тестовая печать отправлена"
        } else {
            printerStatus = "❌ Ошибка отправки тестовой печати"
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            refreshStatus()
        }
    }
    
    private func openLog(_ path: String) {
        let task = Process()
        task.launchPath = "/usr/bin/open"
        task.arguments = ["-a", "Console", path]
        task.launch()
    }
}

struct SystemPrinterView_Previews: PreviewProvider {
    static var previews: some View {
        SystemPrinterView()
    }
}
