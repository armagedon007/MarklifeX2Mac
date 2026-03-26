import Foundation
import CoreBluetooth

/// Модель принтера
struct PrinterDevice: Identifiable, Equatable {
    let id: UUID
    let name: String
    let address: String
    var connectionType: ConnectionType
    var status: DeviceStatus
    var batteryLevel: Int?
    var paperLevel: Int?
    var paperWidth: Double?
    var firmwareVersion: String?
    var serialNumber: String?
    var macAddress: String?
    var autoShutdownMinutes: Int?
    
    enum ConnectionType: String, Codable {
        case bluetooth
        case usb
        case wifi
        case network
    }
    
    enum DeviceStatus: String, Codable {
        case disconnected
        case connecting
        case connected
        case printing
        case error
    }
    
    static func == (lhs: PrinterDevice, rhs: PrinterDevice) -> Bool {
        lhs.id == rhs.id
    }
}

/// Настройки печати
struct PrintSettings: Codable {
    var density: Int = 3  // 1-5
    var speed: Int = 3    // 1-5
    var copies: Int = 1
    var orientation: Orientation = .portrait
    var mirror: Bool = false
    
    enum Orientation: String, Codable {
        case portrait, landscape
    }
}
