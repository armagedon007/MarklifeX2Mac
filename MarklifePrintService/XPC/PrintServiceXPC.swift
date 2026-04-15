import AppKit
import Foundation

/// XPC сервис для приёма заданий печати от Agent
class PrintServiceXPC {
    static let shared = PrintServiceXPC()

    private let jobsDir: String = "/var/spool/cups/tmp/marklife-jobs"
    private let guiSocketPath: String = "/tmp/marklife-print-gui.sock"  // Socket для связи с Agent
    private let agentSocketPath: String = "/tmp/marklife-print-agent.sock"
    private var printEngine: PrintEngine?
    private var fileCheckTimer: Timer?
    private var serverSocket: Int32 = -1

    private init() {
        // Обработка сигналов для корректного завершения
        signal(SIGTERM) { _ in
            PrintServiceXPC.shared.stopSocketServer()
            exit(0)
        }
        signal(SIGINT) { _ in
            PrintServiceXPC.shared.stopSocketServer()
            exit(0)
        }
    }
    
    deinit {
        stopSocketServer()
    }

    func start() {
        // Создаём socket для приёма заданий от Agent
        startGUISocketServer()
        
        // Таймер для проверки новых файлов (fallback)
        /*DispatchQueue.main.async {
            self.fileCheckTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) {
                [weak self] _ in
                self?.checkNewJobs()
            }
        }*/

        //print("[XPC] PrintService started, GUI socket: \(guiSocketPath)")
    }

    /// Создаёт socket для приёма заданий от Agent
    func startGUISocketServer() {
        try? FileManager.default.removeItem(atPath: guiSocketPath)

        serverSocket = socket(AF_UNIX, SOCK_STREAM, 0)
        guard serverSocket >= 0 else { return }

        var addr = sockaddr_un()
        addr.sun_family = sa_family_t(AF_UNIX)
        
        withUnsafeMutablePointer(to: &addr.sun_path.0) { ptr in
            guiSocketPath.withCString { strcpy(ptr, $0) }
        }
        
        let addrSize = socklen_t(MemoryLayout<sockaddr_un>.size)
        guard withUnsafePointer(to: &addr) { ptr in
            ptr.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                bind(serverSocket, $0, addrSize)
            }
        } == 0 else {
            let err = errno
            print("[XPC] bind error: \(String(cString: strerror(err))) (errno=\(err))")
            close(serverSocket)
            return
        }
        chmod(guiSocketPath, 0o666)
        guard listen(serverSocket, 5) == 0 else {
            close(serverSocket)
            return
        }

        print("[XPC] GUI socket server started: \(guiSocketPath)")

        DispatchQueue.global().async { [weak self] in
            self?.acceptConnections()
        }
    }
    
    /// Создаёт socket для CUPS backend (когда принтер подключен)
    func startSocketServer() {
        // Этот socket создаётся агентом, не приложением
        // Оставляем для совместимости, но не создаём ничего
        print("Socket creation delegated to Agent")
    }

    func stopSocketServer() {
        sendDisconnectToAgent()
        print("GUI socket server stopped")
    }
    
    /// Отправляет команду агенту
    func sendToAgent(_ cmd: String) {    
        let fd = socket(AF_UNIX, SOCK_STREAM, 0)
        guard fd >= 0 else { return }
        var addr = sockaddr_un()
        addr.sun_family = sa_family_t(AF_UNIX)
        withUnsafeMutablePointer(to: &addr.sun_path.0) { ptr in
            agentSocketPath.withCString { strcpy(ptr, $0) }
        }
        let addrSize = socklen_t(MemoryLayout<sockaddr_un>.size)
        if withUnsafePointer(to: &addr) { ptr in
            ptr.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                connect(fd, $0, addrSize)
            }
        } == 0 {
            ("GUI->" + cmd).withCString { write(fd, $0, cmd.count + 5) }
            print("[XPC] Sent to agent: \(cmd)")
        }
        
        close(fd)
    }
    
    /// Отправляет DISCONNECT агенту при закрытии приложения
    func sendDisconnectToAgent() {
        sendToAgent("DISCONNECT\n")
    }
    
    /// Запрашивает создание CUPS socket у агента
    func requestCUPSSocket() {
        sendToAgent("CONNECT\n")
    }

    private func acceptConnections() {
        while serverSocket >= 0 {
            var clientAddr = sockaddr_un()
            var len = socklen_t(MemoryLayout<sockaddr_un>.size)
            let clientFD = withUnsafeMutablePointer(to: &clientAddr) { ptr in
                ptr.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                    accept(serverSocket, $0, &len)
                }
            }

            guard clientFD >= 0 else { continue }
            DispatchQueue.global().async { [weak self] in
                self?.handleAgentConnection(clientFD: clientFD)
            }
        }
    }

    private func handleAgentConnection(clientFD: Int32) {
        defer { close(clientFD) }

        // Читаем команды от агента
        var buf = [UInt8](repeating: 0, count: 1024)
        
        while true {
            let n = read(clientFD, &buf, buf.count)
            if n <= 0 { break }
            
            let data = Data(buf.prefix(n))
            guard let cmd = String(data: data, encoding: .utf8) else { continue }
            
            let lines = cmd.split(separator: "\n", omittingEmptySubsequences: true)
            for line in lines {
                handleCommand(String(line), clientFD: clientFD)
            }
        }
    }
    
    private func handleCommand(_ command: String, clientFD: Int32) {
        var cmd = command
        print("[XPC] Source Command: \(command)")
        if cmd.hasPrefix("GUI->") {
            return
        }
        cmd = String(cmd.dropFirst(7)) //remove AGENT->

        print("[XPC] Command: \(cmd)")
        
        if cmd.hasPrefix("PRINT|") {
            // PRINT|jobId|width|height|density|copies|filePath
            let parts = cmd.dropFirst(6).split(separator: "|").map(String.init)
            guard parts.count >= 6 else { return }
            
            let jobId = parts[0]
            let width = Int(parts[1]) ?? 40
            let height = Int(parts[2]) ?? 30
            let density = Int(parts[3]) ?? 2
            let copies = Int(parts[4]) ?? 1
            let rotated = Int(parts[5]) ?? 0
            let filePath = parts[6]
            
            print("[XPC] Job: \(jobId), file: \(filePath), copies: \(copies)")
            
            let fileURL = URL(fileURLWithPath: filePath)
            let tempFilePath = filePath  // сохраняем для удаления
            
            processPrintJob(fileURL: fileURL, jobId: jobId, title: "Print", width: width, height: height, density: density, copies: copies, rotated: rotated) {
                // Callback после успешной печати - удаляем временный файл
                //print("[XPC] Print completed, deleting temp file: \(tempFilePath)")
                //try? FileManager.default.removeItem(atPath: tempFilePath)
            }
            
            // Отвечаем агенту
            let response = "PRINT_OK|\(jobId)|\(filePath)\n"
            sendToAgent(response)
        }
        else if cmd.hasPrefix("PING") {
            // Отвечаем на ping
            let response = "PONG\n"
            sendToAgent(response)
        }
        else if cmd.hasPrefix("STATUS") {
            // Отправляем статус
            let connected = AppState.shared.isConnected ? "connected" : "disconnected"
            let response = "STATUS|\(connected)\n"
            sendToAgent(response)
        }
    }

    /*private func checkNewJobs() {
        // Fallback: проверяем файлы уведомлений
        let notifyFile = "\(jobsDir)/job-notify.dat"
        
        guard FileManager.default.fileExists(atPath: notifyFile) else { return }

        guard let content = try? String(contentsOfFile: notifyFile, encoding: .utf8),
            !content.isEmpty
        else { return }
        
        let lines = content.split(separator: "\n", omittingEmptySubsequences: true)
        for line in lines {
            if line.hasPrefix("JOB|") {
                // JOB|jobId|width|height|density|copies|filePath
                let parts = line.dropFirst(4).split(separator: "|").map(String.init)
                guard parts.count >= 6 else { continue }
                
                let jobId = parts[0]
                let width = Int(parts[1]) ?? 40
                let height = Int(parts[2]) ?? 30
                let density = Int(parts[3]) ?? 2
                let copies = Int(parts[4]) ?? 1
                let filePath = parts[5]
                
                print("Found job from file: \(jobId)")
                let fileURL = URL(fileURLWithPath: filePath)
                processPrintJob(fileURL: fileURL, jobId: jobId, title: "Print", width: width, height: height, density: density, copies: copies)
            }
        }

        try? FileManager.default.removeItem(atPath: notifyFile)
    }*/

    private func processPrintJob(
        fileURL: URL, jobId: String = "", title: String = "", width: Int = 40, height: Int = 30,
        density: Int = 2, copies: Int = 1, rotated: Int = 0, onComplete: (() -> Void)? = nil
    ) {
        guard AppState.shared.isConnected else {
            print("[XPC] Printer not connected")
            return
        }

        print("[XPC] Printing: \(title) (Job: \(jobId))")
        print("[XPC] File: \(fileURL.path)")
        print("[XPC] Params: \(width)x\(height) mm, density=\(density), copies=\(copies)")

        if printEngine == nil {
            printEngine = PrintEngine(bluetoothManager: AppState.shared.bluetoothManager)
        }

        printEngine?.printFile(
            url: fileURL, width: width, height: height, density: density, copies: copies, rotated: rotated)

        // После успешной печати вызываем callback
        onComplete?()
        
        print("[XPC] Job sent to printer")
    }
}
