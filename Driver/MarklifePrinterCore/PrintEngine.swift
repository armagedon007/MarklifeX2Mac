import Foundation
import CoreGraphics
import AppKit
import zlib

/// Движок печати для принтеров Marklife X2 BLE
/// Конвертирует изображения в команды принтера используя протокол X2 BLE (protocol 8)
public class MarklifePrintEngine {
    
    /// Конвертация изображения в команды принтера
    /// - Parameters:
    ///   - image: Исходное изображение
    ///   - width: Ширина этикетки в мм
    ///   - height: Высота этикетки в мм
    ///   - density: Плотность печати (1-3)
    /// - Returns: Данные команд для отправки на принтер
    public static func generatePrintCommands(
        image: NSImage,
        width: Int,
        height: Int,
        density: Int
    ) -> Data? {
        // Масштабируем изображение под размер этикетки
        // 203 DPI = 8 точек на мм
        let dotsPerMM: CGFloat = 8.0
        let targetWidthPx = Int(CGFloat(width) * dotsPerMM)
        let targetHeightPx = Int(CGFloat(height) * dotsPerMM)
        
        guard let scaledImage = scaleImage(image, toWidth: targetWidthPx, height: targetHeightPx) else {
            return nil
        }
        
        guard let cgImage = scaledImage.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            return nil
        }
        
        let imageWidth = cgImage.width
        let imageHeight = cgImage.height
        
        // Конвертируем в монохромный bitmap
        guard let bitmapData = imageProcess(cgImage: cgImage, threshold: 128) else {
            return nil
        }
        
        // Сжимаем данные используя zlib с windowBits=10 (как в iOS)
        guard let compressedData = compressBitmapData(bitmapData) else {
            // Если сжатие не удалось, используем несжатые данные
            return buildPrintCommands(
                imageWidth: imageWidth,
                imageHeight: imageHeight,
                bitmapData: bitmapData,
                density: density
            )
        }
        
        return buildPrintCommands(
            imageWidth: imageWidth,
            imageHeight: imageHeight,
            bitmapData: compressedData,
            density: density
        )
    }
    
    /// Масштабирование изображения
    private static func scaleImage(_ image: NSImage, toWidth width: Int, height: Int) -> NSImage? {
        let targetSize = NSSize(width: width, height: height)
        
        guard let bitmapRep = NSBitmapImageRep(
            bitmapDataPlanes: nil,
            pixelsWide: width,
            pixelsHigh: height,
            bitsPerSample: 8,
            samplesPerPixel: 4,
            hasAlpha: true,
            isPlanar: false,
            colorSpaceName: .deviceRGB,
            bytesPerRow: width * 4,
            bitsPerPixel: 32
        ) else {
            return nil
        }
        
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmapRep)
        
        // Белый фон
        NSColor.white.setFill()
        NSRect(origin: .zero, size: targetSize).fill()
        
        // Рисуем изображение с сохранением пропорций
        let imageSize = image.size
        let imageAspect = imageSize.width / imageSize.height
        let targetAspect = CGFloat(width) / CGFloat(height)
        
        var drawRect = NSRect(origin: .zero, size: targetSize)
        
        if imageAspect > targetAspect {
            let scaledHeight = CGFloat(width) / imageAspect
            drawRect.origin.y = (CGFloat(height) - scaledHeight) / 2
            drawRect.size.height = scaledHeight
        } else {
            let scaledWidth = CGFloat(height) * imageAspect
            drawRect.origin.x = (CGFloat(width) - scaledWidth) / 2
            drawRect.size.width = scaledWidth
        }
        
        image.draw(in: drawRect)
        NSGraphicsContext.restoreGraphicsState()
        
        let scaledImage = NSImage(size: targetSize)
        scaledImage.addRepresentation(bitmapRep)
        
        return scaledImage
    }
    
    /// Обработка изображения в монохромный bitmap
    private static func imageProcess(cgImage: CGImage, threshold: Int) -> Data? {
        let width = cgImage.width
        let height = cgImage.height
        let widthBytes = (width + 7) / 8
        let totalBytes = widthBytes * height
        
        var bitmapData = Data(count: totalBytes)
        
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        let bytesPerPixel = 4
        let bytesPerRow = bytesPerPixel * width
        let bitsPerComponent = 8
        
        var pixelData = [UInt8](repeating: 0, count: width * height * bytesPerPixel)
        
        guard let context = CGContext(
            data: &pixelData,
            width: width,
            height: height,
            bitsPerComponent: bitsPerComponent,
            bytesPerRow: bytesPerRow,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return nil
        }
        
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        
        // Конвертируем пиксели в монохромный bitmap
        bitmapData.withUnsafeMutableBytes { ptr in
            guard let baseAddress = ptr.baseAddress else { return }
            let bytes = baseAddress.assumingMemoryBound(to: UInt8.self)
            
            for y in 0..<height {
                for x in 0..<width {
                    let pixelIndex = (y * width + x) * bytesPerPixel
                    let r = Int(pixelData[pixelIndex])
                    let g = Int(pixelData[pixelIndex + 1])
                    let b = Int(pixelData[pixelIndex + 2])
                    
                    let brightness = (r + g + b) / 3
                    
                    if brightness < threshold {
                        let byteIndex = y * widthBytes + (x / 8)
                        let bitIndex = 7 - (x % 8)
                        bytes[byteIndex] |= (1 << bitIndex)
                    }
                }
            }
        }
        
        return bitmapData
    }
    
    /// Сжатие bitmap данных используя zlib с windowBits=10 (как в iOS)
    private static func compressBitmapData(_ data: Data) -> Data? {
        return data.withUnsafeBytes { (sourcePtr: UnsafeRawBufferPointer) -> Data? in
            guard let sourceAddress = sourcePtr.baseAddress else { return nil }
            
            let sourceSize = data.count
            let destSize = sourceSize + sourceSize / 1000 + 12 + 6
            var destBuffer = Data(count: destSize)
            
            let compressedSize = destBuffer.withUnsafeMutableBytes { (destPtr: UnsafeMutableRawBufferPointer) -> Int in
                guard let destAddress = destPtr.baseAddress else { return 0 }
                
                var stream = z_stream()
                stream.next_in = UnsafeMutablePointer(mutating: sourceAddress.assumingMemoryBound(to: UInt8.self))
                stream.avail_in = uInt(sourceSize)
                stream.next_out = destAddress.assumingMemoryBound(to: UInt8.self)
                stream.avail_out = uInt(destSize)
                
                let initResult = deflateInit2_(
                    &stream,
                    Z_DEFAULT_COMPRESSION,
                    Z_DEFLATED,
                    10,  // windowBits = 10 (1024 bytes window, zlib format)
                    8,
                    Z_DEFAULT_STRATEGY,
                    ZLIB_VERSION,
                    Int32(MemoryLayout<z_stream>.size)
                )
                
                guard initResult == Z_OK else { return 0 }
                
                let deflateResult = deflate(&stream, Z_FINISH)
                let compressedSize = destSize - Int(stream.avail_out)
                
                deflateEnd(&stream)
                
                guard deflateResult == Z_STREAM_END else { return 0 }
                
                return compressedSize
            }
            
            if compressedSize > 0 && compressedSize < destSize {
                return destBuffer.prefix(compressedSize)
            }
            
            return nil
        }
    }
    
    /// Формирование команд печати X2 BLE (протокол 8)
    private static func buildPrintCommands(
        imageWidth: Int,
        imageHeight: Int,
        bitmapData: Data,
        density: Int
    ) -> Data {
        var commands = Data()
        
        // Плотность: 1->3, 2->8, 3->14
        let densityValue: UInt8
        switch density {
        case 1: densityValue = 3
        case 3: densityValue = 14
        default: densityValue = 8
        }
        
        // 1. Set density (0x1F 0x70 0x02 <density>)
        commands.append(contentsOf: [0x1F, 0x70, 0x02, densityValue])
        
        // 2. Wakeup (12 zero bytes)
        commands.append(Data(repeating: 0x00, count: 12))
        
        // 3. Enable printer (0x1F 0xC0 0x01 0x00)
        commands.append(contentsOf: [0x1F, 0xC0, 0x01, 0x00])
        
        // 4. Adjust position BEFORE bitmap (0x1F 0x11 0x51 0x00 0x00)
        commands.append(contentsOf: [0x1F, 0x11, 0x51, 0x00, 0x00])
        
        // 5. Bitmap command
        // Format: 0x1F 0x10 <widthHigh> <widthLow> <heightHigh> <heightLow> <size32bit> <data>
        let widthBytes = (imageWidth + 7) / 8
        let widthHigh = UInt8((widthBytes >> 8) & 0xFF)
        let widthLow = UInt8(widthBytes & 0xFF)
        let heightHigh = UInt8((imageHeight >> 8) & 0xFF)
        let heightLow = UInt8(imageHeight & 0xFF)
        
        let dataSize = UInt32(bitmapData.count)
        let size1 = UInt8((dataSize >> 24) & 0xFF)
        let size2 = UInt8((dataSize >> 16) & 0xFF)
        let size3 = UInt8((dataSize >> 8) & 0xFF)
        let size4 = UInt8(dataSize & 0xFF)
        
        commands.append(contentsOf: [0x1F, 0x10, widthHigh, widthLow, heightHigh, heightLow, size1, size2, size3, size4])
        commands.append(bitmapData)
        
        // 6. Printer location (0x1F 0x12 0x20 0x00)
        commands.append(contentsOf: [0x1F, 0x12, 0x20, 0x00])
        
        // 7. Stop command (0x1F 0xC0 0x01 0x01)
        commands.append(contentsOf: [0x1F, 0xC0, 0x01, 0x01])
        
        // 8. Adjust position AFTER bitmap (0x1F 0x11 0x50 0x00 0x00)
        commands.append(contentsOf: [0x1F, 0x11, 0x50, 0x00, 0x00])
        
        return commands
    }
}
