#!/usr/bin/swift
//
// CUPS фильтр для принтеров Marklife
//

import Darwin
import Foundation

let dataDir: String = "/var/spool/cups/tmp/marklife-jobs"
let socketPath: String = "/var/spool/cups/tmp/marklife-print.sock"
let logFile: String = "/var/spool/cups/tmp/marklife-filter.log"

// Функция логирования
func log(_ msg: String) {
    let timestamp = ISO8601DateFormatter().string(from: Date())
    let line = "[\(timestamp)] \(msg)\n"

    // Логируем в stderr
    fputs(line, stderr)

    // Также пишем в файл
    try? line.write(toFile: logFile, atomically: true, encoding: .utf8)
}

let args: [String] = CommandLine.arguments

if args.count < 7 {
    print("ERROR: Too few arguments\n")
    exit(1)
}

let jobId: String = args[1]
let user: String = args[2]
let title: String = args[3]
let copiesArg: String = args[4]  // количество копий
let options: String = args[5]
let inputFile: String = args[6]

var width: Int = 40
var height: Int = 30
var density: Int = 2
var copies: Int = Int(copiesArg) ?? 1  // парсим copies из аргумента

let parts: [String.SubSequence] = options.split(separator: " ")
for part: String.SubSequence in parts {
    let kv: [Substring.SubSequence] = part.split(separator: "=")
    if kv.count == 2 {
        let key: String = String(kv[0])
        let value: String = String(kv[1])
        if key == "PageSize" {
            let size: String = value.replacingOccurrences(of: "mm", with: "")
            let dims: [String.SubSequence] = size.split(separator: "x")
            if dims.count == 2 {
                width = Int(dims[0]) ?? 40
                height = Int(dims[1]) ?? 30
            }
        } else if key == "density" {
            density = Int(value) ?? 2
        } else if key == "copies" {
            copies = Int(value) ?? copies
        }
    }
}

print("Job \(jobId): filter started\n")

var data: Data
do {
    let url: URL = URL(fileURLWithPath: inputFile)
    data = try Data(contentsOf: url)
} catch {
    fputs("ERROR: failed to read printFile: \(error)\n", stderr)
    exit(1)
}

// Проверяем что socket существует (сервис подключен к BT)
if !FileManager.default.fileExists(atPath: socketPath) {
    fputs("ERROR: Printer not connected. Please check Bluetooth connection.\n", stderr)
    exit(1)
}

var st = stat()
if stat(socketPath, &st) == 0 {
    let mtime = st.st_mtimespec.tv_sec
    let now = time(nil)
    if (now - mtime) > 60 {
        fputs("ERROR: Printer not connected. Please run Bluetooth driver.\n", stderr)
        exit(1)
    }
}

// Write JOB notification to file (включаем copies)
let msg: String = "DATA|\(jobId)|\(user)|\(title)|\(width)|\(height)|\(density)|\(copies)|\(inputFile)\n"
let notifyFile: String = "\(dataDir)/notify.dat"
try? msg.write(toFile: notifyFile, atomically: true, encoding: .utf8)

print("Job \(jobId): completed\n")
exit(0)
