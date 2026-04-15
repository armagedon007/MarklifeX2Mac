import AppKit
import Foundation

// MarklifePrintAgent - запускается от root
// Отвечает за: создание socket, чтение файлов из /var/spool/cups/

let jobsDir: String = "/var/spool/cups/tmp/marklife-jobs"
let socketPath: String = "/var/spool/cups/tmp/marklife-print.sock"
let guiSocketPath: String = "/tmp/marklife-print-gui.sock"
let agentSocketPath: String = "/tmp/marklife-print-agent.sock"

var serverSocket: Int32 = -1
var printSocket: Int32 = -1
var cupsSocket: Int32 = -1 // Отдельный сокет для CUPS

var fileCheckTimer: Timer?

// MARK: - Состояние

var isGUIConnected = false
var cupsSocketActive = false

// MARK: - Обработка клиента (CUPS filter)

func handleCupsClient(clientFD: Int32) {
    // defer { close(clientFD) }

    // Читаем header
    var buf = [UInt8](repeating: 0, count: 512)
    var headerData = Data()

    while true {
        let n = read(clientFD, &buf, buf.count)
        if n <= 0 { return }
        headerData.append(contentsOf: buf.prefix(n))
        if headerData.contains(0x0A) { break }
    }

    guard let header = String(data: headerData, encoding: .utf8),
          let line = header.split(separator: "").first.map(String.init),
          line.hasPrefix("DATA|")
    else { return }

    let parts = line.dropFirst(5).split(separator: "|").map(String.init)
    guard parts.count >= 7 else { return }

    let jobId = parts[0]
    let inputFile = parts[8] // путь к файлу задания в /var/spool/cups/tmp/

    // Отправляем задание GUI через socket
    sendJobToGUI(jobId: jobId, width: Int(parts[3]) ?? 40, height: Int(parts[4]) ?? 30,
                 density: Int(parts[5]) ?? 2, copies: Int(parts[6]) ?? 1,
                 rotated: Int(parts[7]) ?? 0, filePath: inputFile)
}

// MARK: - Отправка задания в GUI через XPC или файл

func sendJobToGUI(jobId: String, width: Int, height: Int, density: Int, copies: Int, rotated: Int, filePath: String) {
    print("[Agent] Received job \(jobId), input file: \(filePath)")

    // Читаем содержимое исходного файла
    guard let printData = try? Data(contentsOf: URL(fileURLWithPath: filePath)) else {
        print("[Agent] Failed to read input file: \(filePath)")
        return
    }

    // Копируем в /tmp/{originalFileName}
    let originalFileName = (filePath as NSString).lastPathComponent
    let tempFilePath = "/tmp/\(originalFileName)"
    try? printData.write(to: URL(fileURLWithPath: tempFilePath))
    chmod(tempFilePath, 0o666)
    print("[Agent] Copied to /tmp/\(originalFileName), \(printData.count) bytes")

    // Удаляем исходный файл из /var/spool/cups/
    try? FileManager.default.removeItem(atPath: filePath)
    print("[Agent] Deleted original file: \(filePath)")

    // Также отправляем через socket если GUI слушает
    sendToGUISocket(jobId: jobId, width: width, height: height, density: density, copies: copies, rotated: rotated, filePath: tempFilePath)
}

// MARK: - XPC socket для связи с GUI

func startGUISocketServer() {
    try? FileManager.default.removeItem(atPath: agentSocketPath)

    printSocket = socket(AF_UNIX, SOCK_STREAM, 0)
    guard printSocket >= 0 else { return }

    var addr = sockaddr_un()
    addr.sun_family = sa_family_t(AF_UNIX)

    withUnsafeMutablePointer(to: &addr.sun_path.0) { ptr in
        agentSocketPath.withCString { strcpy(ptr, $0) }
    }

    let addrSize = socklen_t(MemoryLayout<sockaddr_un>.size)
    guard withUnsafePointer(to: &addr) { ptr in
        ptr.withMemoryRebound(to: sockaddr.self, capacity: 1) {
            bind(printSocket, $0, addrSize)
        }
    } == 0 else {
        close(printSocket)
        return
    }

    chmod(agentSocketPath, 0o666)
    guard listen(printSocket, 5) == 0 else {
        close(printSocket)
        return
    }

    print("[Agent] GUI socket server started: \(agentSocketPath)")

    // Принимаем соединения от GUI
    DispatchQueue.global().async {
        while printSocket >= 0 {
            var clientAddr = sockaddr_un()
            var len = socklen_t(MemoryLayout<sockaddr_un>.size)

            let clientFD = withUnsafeMutablePointer(to: &clientAddr) { ptr in
                ptr.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                    accept(printSocket, $0, &len)
                }
            }

            guard clientFD >= 0 else { continue }

            DispatchQueue.global().async {
                handleGUIConnection(clientFD: clientFD)
            }
        }
    }
}

func print(_ msg: String) {
    let timestamp = ISO8601DateFormatter().string(from: Date())
    let line = "[\(timestamp)] \(msg)\n"

    // Логируем в stderr
    fputs(line, stderr)

    let logURL = URL(fileURLWithPath: "/tmp/marklife-agent.log")
    do {
        // Открываем файл для добавления
        let fileHandle = try FileHandle(forWritingTo: logURL)
        defer { try? fileHandle.close() }
        fileHandle.seekToEndOfFile()
        if let data = line.data(using: .utf8) {
            fileHandle.write(data)
        }
    } catch {
        // Если файла нет или ошибка открытия — создаём и записываем
        try? line.write(to: logURL, atomically: true, encoding: .utf8)
    }
}

func handleGUIConnection(clientFD: Int32) {
    isGUIConnected = true

    // Читаем команды от GUI
    var buf = [UInt8](repeating: 0, count: 256)

    while true {
        let n = read(clientFD, &buf, buf.count)
        if n <= 0 { break }

        let data = Data(buf.prefix(n))
        guard var cmd = String(data: data, encoding: .utf8) else { continue }

        print(cmd)

        if cmd.hasPrefix("AGENT->") {
            continue
        }
        cmd = String(cmd.dropFirst(5)) // remove GUI->

        print("[Agent] GUI command: \(cmd)")

        // Обработка команд
        if cmd.hasPrefix("DISCONNECT") {
            // GUI закрывается
            print("[Agent] Stopping CUPS socket: \(socketPath)")
            closeCupsSocket()
        } else if cmd.hasPrefix("CONNECT") {
            // Запуск CUPS socket по запросу GUI
            print("[Agent] Starting CUPS socket: \(socketPath)")
            createCupsSocket()
        } else if cmd.hasPrefix("STATUS") {
            let status = String(cmd.dropFirst(7))
            print("[Agent] Printer status: \(status)")
            // Если принтер подключен, создаём CUPS socket
            if cmd.contains("connected") {
                print("[Agent] Printer connected, starting CUPS socket")
                createCupsSocket()
            } else {
                closeCupsSocket()
            }
        } else if cmd.hasPrefix("PRINT_OK") {
            let parts = cmd.dropFirst(9).split(separator: "|").map(String.init)
            let jobId = parts[0]
            let tempFilePath = parts[1] ?? ""
            print("[Agent] Print completed, deleting temp file: \(tempFilePath)")
            try? FileManager.default.removeItem(atPath: tempFilePath)
        }
    }
}

func sendToGUISocket(jobId: String, width: Int, height: Int, density: Int, copies: Int, rotated: Int, filePath: String) {
    // Пробуем подключиться к GUI socket (PrintService слушает на этом пути)

    let fd = socket(AF_UNIX, SOCK_STREAM, 0)
    guard fd >= 0 else { return }

    var addr = sockaddr_un()
    addr.sun_family = sa_family_t(AF_UNIX)

    withUnsafeMutablePointer(to: &addr.sun_path.0) { ptr in
        guiSocketPath.withCString { strcpy(ptr, $0) }
    }

    let addrSize = socklen_t(MemoryLayout<sockaddr_un>.size)

    if withUnsafePointer(to: &addr) { ptr in
        ptr.withMemoryRebound(to: sockaddr.self, capacity: 1) {
            connect(fd, $0, addrSize)
        }
    } == 0 {
        let msg = "AGENT->PRINT|\(jobId)|\(width)|\(height)|\(density)|\(copies)|\(rotated)|\(filePath)\n"
        msg.withCString { write(fd, $0, msg.count) }
        print("[Agent] Sent job to GUI via socket")
    }

    close(fd)
}

// MARK: - Мониторинг новых файлов

func startFileMonitor() {
    try? FileManager.default.createDirectory(atPath: jobsDir, withIntermediateDirectories: true)

    // Таймер для проверки новых файлов (fallback)
    DispatchQueue.main.async {
        fileCheckTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) {
            _ in
            checkNewJobs()
        }
    }
}

func checkNewJobs() {
    if !isGUIConnected {
        return
    }

    // Обновляем время socket для проверки активности
    if FileManager.default.fileExists(atPath: socketPath) {
        let newTime = Date()
        let tv = timeval(tv_sec: Int(newTime.timeIntervalSince1970), tv_usec: 0)
        var times = [tv, tv]
        utimes(socketPath, &times)
    } else {
        createCupsSocket()
    }

    let notifyFile = "\(jobsDir)/notify.dat"

    guard FileManager.default.fileExists(atPath: notifyFile) else { return }

    guard let content = try? String(contentsOfFile: notifyFile, encoding: .utf8),
          !content.isEmpty
    else { return }

    let lines = content.split(separator: "\n", omittingEmptySubsequences: true)
    for line in lines {
        if line.hasPrefix("DATA|") {
            // DATA|jobId|user|title|width|height|density|copies|inputFile
            let parts = line.dropFirst(4).split(separator: "|").map(String.init)
            guard parts.count >= 6 else { continue }

            let jobId = parts[0]
            let width = Int(parts[3]) ?? 40
            let height = Int(parts[4]) ?? 30
            let density = Int(parts[5]) ?? 2
            let copies = Int(parts[6]) ?? 1
            let rotated = Int(parts[7]) ?? 0
            let filePath = parts[8]

            print("Found job from file: \(jobId)")
            sendJobToGUI(jobId: jobId, width: width, height: height, density: density, copies: copies, rotated: rotated, filePath: filePath)
        }
    }

    try? FileManager.default.removeItem(atPath: notifyFile)
}

func processJobFile(path: String) {
    print("[Agent] Processing job file: \(path)")
    guard let data = try? Data(contentsOf: URL(fileURLWithPath: path)) else { return }
    // Обработка данных задания...
}

// MARK: - Проверка статуса принтера

func checkPrinterStatus() {
    print("[Agent] check Printer Status")
    // Подключаемся к GUI и запрашиваем статус
    let fd = socket(AF_UNIX, SOCK_STREAM, 0)
    guard fd >= 0 else { return }

    var addr = sockaddr_un()
    addr.sun_family = sa_family_t(AF_UNIX)

    withUnsafeMutablePointer(to: &addr.sun_path.0) { ptr in
        guiSocketPath.withCString { strcpy(ptr, $0) }
    }

    let addrSize = socklen_t(MemoryLayout<sockaddr_un>.size)

    if withUnsafePointer(to: &addr) { ptr in
        ptr.withMemoryRebound(to: sockaddr.self, capacity: 1) {
            connect(fd, $0, addrSize)
        }
    } == 0 {
        // Запрашиваем статус
        "AGENT->STATUS\n".withCString { write(fd, $0, 14) }
    }

    close(fd)
}

func createCupsSocket() {
    // Создаём CUPS socket
    try? FileManager.default.removeItem(atPath: socketPath)

    let newSocket = socket(AF_UNIX, SOCK_STREAM, 0)
    guard newSocket >= 0 else {
        print("[Agent] Failed to create CUPS socket")
        return
    }

    var addr = sockaddr_un()
    addr.sun_family = sa_family_t(AF_UNIX)

    withUnsafeMutablePointer(to: &addr.sun_path.0) { ptr in
        socketPath.withCString { strcpy(ptr, $0) }
    }

    let addrSize = socklen_t(MemoryLayout<sockaddr_un>.size)
    if withUnsafePointer(to: &addr) { ptr in
        ptr.withMemoryRebound(to: sockaddr.self, capacity: 1) {
            bind(newSocket, $0, addrSize)
        }
    } == 0 {
        chmod(socketPath, 0o666)
        if listen(newSocket, 5) == 0 {
            print("[Agent] CUPS socket created: \(socketPath)")
            cupsSocket = newSocket
            cupsSocketActive = true
            isGUIConnected = true

            // Запускаем accept в фоне
            DispatchQueue.global().async {
                while cupsSocket >= 0 {
                    var clientAddr = sockaddr_un()
                    var len = socklen_t(MemoryLayout<sockaddr_un>.size)
                    let clientFD = withUnsafeMutablePointer(to: &clientAddr) { ptr in
                        ptr.withMemoryRebound(to: sockaddr.self, capacity: 1) {
                            accept(cupsSocket, $0, &len)
                        }
                    }
                    if clientFD >= 0 {
                        DispatchQueue.global().async {
                            handleCupsClient(clientFD: clientFD)
                        }
                    }
                }
            }
        } else {
            close(newSocket)
        }
    } else {
        close(newSocket)
    }
}

// MARK: - Главная функция

func main() {
    print("[Agent] MarklifePrintAgent starting...")
    print("[Agent] Jobs dir: \(jobsDir)")

    // Создаём папки
    try? FileManager.default.createDirectory(atPath: jobsDir, withIntermediateDirectories: true)

    // Запускаем GUI socket сервер
    startGUISocketServer()

    // Проверяем статус принтера
    DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
        checkPrinterStatus()

        // Мониторинг файлов
        startFileMonitor()
    }

    // Обработка сигналов
    signal(SIGTERM) { _ in
        stopServers()
        exit(0)
    }
    signal(SIGINT) { _ in
        stopServers()
        exit(0)
    }

    print("[Agent] Agent running")

    // Run loop
    RunLoop.main.run()
}

func closeCupsSocket() {
    isGUIConnected = false
    // print("[Agent] GUI disconnected")

    // Закрываем CUPS socket когда GUI отключился
    if cupsSocketActive {
        print("[Agent] Closing CUPS socket")
        if cupsSocket >= 0 {
            close(cupsSocket)
            cupsSocket = -1
        }
        cupsSocketActive = false
        try? FileManager.default.removeItem(atPath: socketPath)
    }
}

func stopServers() {
    if serverSocket >= 0 {
        close(serverSocket)
        serverSocket = -1
    }
    try? FileManager.default.removeItem(atPath: socketPath)
    print("[Agent] Servers stopped")
}

main()
