import Foundation
import AppKit

/// Монитор очереди печати для CUPS backend
class PrintQueueMonitor {
    private let queuePath = "/tmp/marklife-print-queue"
    private var timer: Timer?
    private let bluetoothManager: BluetoothManager
    
    init(bluetoothManager: BluetoothManager) {
        self.bluetoothManager = bluetoothManager
    }
    
    func start() {
        // Создаем директорию очереди
        try? FileManager.default.createDirectory(atPath: queuePath, withIntermediateDirectories: true)
        
        // Запускаем таймер проверки очереди
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.checkQueue()
        }
        
        NSLog("📡 Print queue monitor started: \(queuePath)")
    }
    
    func stop() {
        timer?.invalidate()
        timer = nil
    }
    
    private func checkQueue() {
        guard let files = try? FileManager.default.contentsOfDirectory(atPath: queuePath) else {
            return
        }
        
        for file in files where file.hasSuffix(".bin") {
            let filePath = "\(queuePath)/\(file)"
            processQueueFile(filePath)
        }
    }
    
    private func processQueueFile(_ path: String) {
        NSLog("📄 Processing queue file: \(path)")
        
        guard let data = try? Data(contentsOf: URL(fileURLWithPath: path)) else {
            NSLog("❌ Failed to read queue file")
            try? FileManager.default.removeItem(atPath: path)
            return
        }
        
        NSLog("📤 Sending \(data.count) bytes to printer")
        
        // Отправляем данные на принтер
        bluetoothManager.sendData(data)
        
        // Ждем немного для завершения отправки
        DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
            // Удаляем файл из очереди
            try? FileManager.default.removeItem(atPath: path)
            NSLog("✅ Queue file processed and removed")
        }
    }
}
