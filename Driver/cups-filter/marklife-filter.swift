#!/usr/bin/swift
//
// CUPS фильтр для принтеров Marklife
//

import Darwin
import Foundation

let jobsDir: String = "/var/spool/cups/tmp/marklife-jobs"
let socketPath: String = "/var/spool/cups/tmp/marklife-print.sock"
let logFile: String = "/var/spool/cups/tmp/marklife-filter.log"

// Функция логирования
func log(_ msg: String) {
    return
    let timestamp = ISO8601DateFormatter().string(from: Date())
    let line = "[\(timestamp)] \(msg)\n"
    // Логируем в stderr
    //fputs(line, stderr)

    // Также пишем в файл
    //try? line.write(toFile: logFile, atomically: true, encoding: .utf8)

    let logURL = URL(fileURLWithPath: logFile)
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

// points -> mm (1 point = 1/72 inch, 1 inch = 25.4 mm)
func pointsToMm(_ points: Double) -> Int {
    return Int(round(points / 72.0 * 25.4))
}

// Custom.WxH - первый параметр это ШИРИНА, второй ВЫСОТА
func parseCustomSize(_ value: String) -> (width: Int, height: Int)? {
    let pattern = "Custom\\.?([0-9.]+)[xX]([0-9.]+)"
    guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive),
        let match = regex.firstMatch(in: value, range: NSRange(value.startIndex..., in: value)),
        let wRange = Range(match.range(at: 1), in: value),
        let hRange = Range(match.range(at: 2), in: value),
        let wVal = Double(value[wRange]),
        let hVal = Double(value[hRange]) else {
        return nil
    }
    return (pointsToMm(wVal), pointsToMm(hVal))
}

// w113h85 - первый w это ШИРИНА, h это ВЫСОТА
func parseWHSize(_ value: String) -> (width: Int, height: Int)? {
    let pattern = "w([0-9]+)h([0-9]+)"
    guard let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive),
        let match = regex.firstMatch(in: value, range: NSRange(value.startIndex..., in: value)),
        let wRange = Range(match.range(at: 1), in: value),
        let hRange = Range(match.range(at: 2), in: value),
        let wVal = Int(value[wRange]),
        let hVal = Int(value[hRange]) else {
        return nil
    }
    return (pointsToMm(Double(wVal)), pointsToMm(Double(hVal)))
}

// 40x30mm - первый это ШИРИНА, второй ВЫСОТА
func parseMMSize(_ value: String) -> (width: Int, height: Int)? {
    let cleaned = value.replacingOccurrences(of: "mm", with: "").replacingOccurrences(of: "MM", with: "")
    let dims = cleaned.split(separator: "x")
    if dims.count == 2,
        let w = Int(dims[0]),
        let h = Int(dims[1]) {
        return (w, h)
    }
    return nil
}

let args: [String] = CommandLine.arguments
fputs("X2 filter start\n", stderr)

if args.count < 7 {
    fputs("ERROR: Too few arguments\n", stderr)
    exit(1)
}

let jobId: String = args[1]
let user: String = args[2]
let title: String = args[3]
let copiesArg: String = args[4]
let options: String = args[5]
let inputFile: String = args[6]

var width: Int = 40
var height: Int = 30
var density: Int = 2
var copies: Int = Int(copiesArg) ?? 1
var foundSize: Bool = false
var orientation: Int = -1 // 0=auto, 1=portrait, 2=landscape

log("Args: \(args)")
log("Options string: \(options)")

let parts: [String.SubSequence] = options.split(separator: " ")
for part: String.SubSequence in parts {
    let kv: [Substring.SubSequence] = part.split(separator: "=")
    if kv.count == 2 {
        let key = String(kv[0])
        let value = String(kv[1])
        
        // media имеет приоритет над PageSize
        if key == "media" || (!foundSize && key == "PageSize") {
            log("Found \(key)=\(value)")
            
            if let size = parseCustomSize(value) {
                width = size.width
                height = size.height
                foundSize = true
                orientation = 0
                log("Parsed Custom size: W=\(width)mm H=\(height)mm")
            } else if let size = parseWHSize(value) {
                width = size.width
                height = size.height
                foundSize = true
                log("Parsed WH size: W=\(width)mm H=\(height)mm")
            } else if let size = parseMMSize(value) {
                width = size.width
                height = size.height
                foundSize = true
                log("Parsed MM size: W=\(width)mm H=\(height)mm")
            } else {
                log("Could not parse size from: \(value)")
            }
        } else if key == "density" {
            density = Int(value) ?? 2
        } else if key == "copies" {
            copies = Int(value) ?? copies
        } else if key.hasPrefix("com.apple.print.preset.Orientation") {
            orientation = Int(value) ?? 0
            log("Orientation: \(orientation)")
        }
    }
}
log("Orientation: \(orientation)")
var rotated = 0
// Auto-rotation: если orientation=0 и width>height, меняем местами
if (orientation == 0 && width < height) || orientation == 2 {
    rotated = 1
    log("Auto-rotated: swapped W=\(height) H=\(width)")
}

log("Final size: \(width)x\(height)mm")

var data: Data
do {
    let url = URL(fileURLWithPath: inputFile)
    data = try Data(contentsOf: url)
} catch {
    fputs("ERROR: failed to read printFile: \(error)\n", stderr)
    exit(1)
}
// Проверяем что socket существует
if !FileManager.default.fileExists(atPath: socketPath) {
    fputs("ERROR: Printer not connected.\n", stderr)
    exit(1)
}

var st = stat()
if stat(socketPath, &st) == 0 {
    let mtime = st.st_mtimespec.tv_sec
    let now = time(nil)
    if (now - mtime) > 60 {
        fputs("ERROR: Printer not connected.\n", stderr)
        exit(1)
    }
}

// Write JOB notification to file
let msg = "DATA|\(jobId)|\(user)|\(title)|\(width)|\(height)|\(density)|\(copies)|\(rotated)|\(inputFile)\n"
log(msg)
try? FileManager.default.createDirectory(atPath: jobsDir, withIntermediateDirectories: true)
chmod(jobsDir, 0o755)
let notifyFile: String = "\(jobsDir)/notify.dat"
try? msg.write(toFile: notifyFile, atomically: true, encoding: .utf8)

fputs("Filter X2 completed\n", stderr)
exit(0)
