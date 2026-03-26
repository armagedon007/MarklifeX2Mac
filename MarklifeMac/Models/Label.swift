import Foundation

/// Модель этикетки
struct Label: Identifiable, Codable {
    let id: UUID
    var name: String
    var width: Double  // в мм
    var height: Double // в мм
    var stickers: [Sticker]
    var createdAt: Date
    var modifiedAt: Date
    
    init(id: UUID = UUID(), name: String, width: Double, height: Double, stickers: [Sticker] = []) {
        self.id = id
        self.name = name
        self.width = width
        self.height = height
        self.stickers = stickers
        self.createdAt = Date()
        self.modifiedAt = Date()
    }
    
    mutating func addSticker(_ sticker: Sticker) {
        stickers.append(sticker)
        modifiedAt = Date()
    }
    
    mutating func removeSticker(at index: Int) {
        guard index < stickers.count else { return }
        stickers.remove(at: index)
        modifiedAt = Date()
    }
    
    mutating func updateSticker(at index: Int, with sticker: Sticker) {
        guard index < stickers.count else { return }
        stickers[index] = sticker
        modifiedAt = Date()
    }
}

/// Базовый протокол для всех стикеров
protocol StickerProtocol: Codable, Identifiable {
    var id: UUID { get }
    var x: Double { get set }
    var y: Double { get set }
    var width: Double { get set }
    var height: Double { get set }
    var rotation: Double { get set }
}

/// Универсальный стикер
enum Sticker: Codable, Identifiable {
    case text(TextSticker)
    case image(ImageSticker)
    case qrCode(QRCodeSticker)
    case barcode(BarcodeSticker)
    case shape(ShapeSticker)
    case line(LineSticker)
    
    var id: UUID {
        switch self {
        case .text(let s): return s.id
        case .image(let s): return s.id
        case .qrCode(let s): return s.id
        case .barcode(let s): return s.id
        case .shape(let s): return s.id
        case .line(let s): return s.id
        }
    }
}

/// Текстовый стикер
struct TextSticker: StickerProtocol {
    let id: UUID
    var x: Double
    var y: Double
    var width: Double
    var height: Double
    var rotation: Double
    
    var text: String
    var fontName: String
    var fontSize: Double
    var isBold: Bool
    var isItalic: Bool
    var alignment: TextAlignment
    
    enum TextAlignment: String, Codable {
        case left, center, right
    }
}

/// Стикер изображения
struct ImageSticker: StickerProtocol {
    let id: UUID
    var x: Double
    var y: Double
    var width: Double
    var height: Double
    var rotation: Double
    
    var imageData: Data
    var maintainAspectRatio: Bool
}

/// QR-код стикер
struct QRCodeSticker: StickerProtocol {
    let id: UUID
    var x: Double
    var y: Double
    var width: Double
    var height: Double
    var rotation: Double
    
    var content: String
    var errorCorrection: ErrorCorrectionLevel
    
    enum ErrorCorrectionLevel: String, Codable {
        case low = "L"
        case medium = "M"
        case quartile = "Q"
        case high = "H"
    }
}

/// Штрих-код стикер
struct BarcodeSticker: StickerProtocol {
    let id: UUID
    var x: Double
    var y: Double
    var width: Double
    var height: Double
    var rotation: Double
    
    var content: String
    var format: BarcodeFormat
    
    enum BarcodeFormat: String, Codable {
        case code128 = "CODE_128"
        case code39 = "CODE_39"
        case ean13 = "EAN_13"
        case ean8 = "EAN_8"
        case upca = "UPC_A"
        case upce = "UPC_E"
    }
}

/// Фигура стикер
struct ShapeSticker: StickerProtocol {
    let id: UUID
    var x: Double
    var y: Double
    var width: Double
    var height: Double
    var rotation: Double
    
    var shape: ShapeType
    var filled: Bool
    var strokeWidth: Double
    
    enum ShapeType: String, Codable {
        case rectangle, circle, ellipse, triangle
    }
}

/// Линия стикер
struct LineSticker: StickerProtocol {
    let id: UUID
    var x: Double
    var y: Double
    var width: Double
    var height: Double
    var rotation: Double
    
    var strokeWidth: Double
    var style: LineStyle
    
    enum LineStyle: String, Codable {
        case solid, dashed, dotted
    }
}
