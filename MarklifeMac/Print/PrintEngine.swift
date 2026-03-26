import Foundation
import CoreGraphics
import AppKit
import PDFKit
import Compression
import zlib

/// Движок печати - конвертирует PDF/изображения в команды принтера
class PrintEngine {
    private let bluetoothManager: BluetoothManager
    
    init(bluetoothManager: BluetoothManager) {
        self.bluetoothManager = bluetoothManager
    }
    
    /// Печать файла по URL
    func printFile(url: URL, width: Int, height: Int, density: Int, copies: Int) {
        print("🖨️ PrintEngine.printFile() - \(url.path)")
        
        // Проверяем расширение
        let ext = url.pathExtension.lowercased()
        
        // Проверяем содержимое файла на сигнатуру PDF
        var isPDF = ext == "pdf"
        if !isPDF, let data = try? Data(contentsOf: url), data.count >= 4 {
            let header = String(data: data.prefix(4), encoding: .ascii)
            isPDF = header == "%PDF"
        }
        
        if isPDF {
            printPDF(url: url, width: width, height: height, density: density, copies: copies)
        } else {
            // Пробуем как изображение
            if let image = NSImage(contentsOf: url) {
                printImage(image, width: width, height: height, density: density, copies: copies)
            } else {
                print("❌ Не удалось загрузить файл: \(url.path)")
            }
        }
    }
    
    /// Печать PDF
    private func printPDF(url: URL, width: Int, height: Int, density: Int, copies: Int) {
        print("[PDF] 🖨️ printPDF() - \(url.path)")
        
        guard let pdfDocument = PDFDocument(url: url) else {
            print("[PDF] ❌ Не удалось открыть PDF")
            return
        }
        
        let pageCount = pdfDocument.pageCount
        print("[PDF] 📄 Страниц в PDF: \(pageCount)")
        
        for pageIndex in 0..<pageCount {
            guard let pdfPage = pdfDocument.page(at: pageIndex) else {
                print("[PDF] ❌ Не удалось получить страницу \(pageIndex)")
                continue
            }
            
            print("[PDF] 📄 Обработка страницы \(pageIndex + 1)/\(pageCount)")
            
            let pageBounds = pdfPage.bounds(for: .mediaBox)
            let scale: CGFloat = 203.0 / 72.0
            let imageSize = NSSize(
                width: pageBounds.width * scale,
                height: pageBounds.height * scale
            )
            
            guard let bitmapRep = NSBitmapImageRep(
                bitmapDataPlanes: nil,
                pixelsWide: Int(imageSize.width),
                pixelsHigh: Int(imageSize.height),
                bitsPerSample: 8,
                samplesPerPixel: 4,
                hasAlpha: true,
                isPlanar: false,
                colorSpaceName: .deviceRGB,
                bytesPerRow: Int(imageSize.width) * 4,
                bitsPerPixel: 32
            ) else {
                print("[PDF] ❌ Не удалось создать bitmap")
                continue
            }
            
            NSGraphicsContext.saveGraphicsState()
            NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: bitmapRep)
            
            NSColor.white.setFill()
            NSRect(origin: .zero, size: imageSize).fill()
            
            if let context = NSGraphicsContext.current?.cgContext {
                context.scaleBy(x: scale, y: scale)
                pdfPage.draw(with: .mediaBox, to: context)
            }
            
            NSGraphicsContext.restoreGraphicsState()
            
            let pageImage = NSImage(size: imageSize)
            pageImage.addRepresentation(bitmapRep)
            
            if let commands = convertImageToPrinterCommands(pageImage, width: width, height: height, density: density) {
                for _ in 1...copies {
                    bluetoothManager.sendData(commands)
                    Thread.sleep(forTimeInterval: 1.0)
                }
                print("[PDF]  ✅ Страница \(pageIndex + 1) напечатана")
            }
            
            if pageIndex < pageCount - 1 {
                Thread.sleep(forTimeInterval: 2.0)
            }
        }
        
        print("[PDF] ✅ PDF напечатан")
    }
    
    /// Конвертация изображения в команды принтера
    private func convertImageToPrinterCommands(_ image: NSImage, width: Int, height: Int, density: Int) -> Data? {
        let dotsPerMM: CGFloat = 8.0
        let targetWidthPx = Int(CGFloat(width) * dotsPerMM)
        let targetHeightPx = Int(CGFloat(height) * dotsPerMM)
        
        guard let scaledImage = scaleImage(image, toWidth: targetWidthPx, height: targetHeightPx),
              let cgImage = scaledImage.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            print("❌ Не удалось масштабировать изображение")
            return nil
        }
        
        guard let bitmapData = imageProcess(cgImage: cgImage, threshold: 128) else {
            print("❌ Не удалось обработать изображение")
            return nil
        }
        
        let compressedData = compressBitmapData(bitmapData) ?? bitmapData
        
        return buildPrintCommands(imageWidth: cgImage.width, imageHeight: cgImage.height, bitmapData: compressedData, density: density)
    }
    
    /// Печать изображения
    private func printImage(_ image: NSImage, width: Int, height: Int, density: Int, copies: Int) {
        print("🖨️ printImage() - \(image.size.width)x\(image.size.height)")
        
        let dotsPerMM: CGFloat = 8.0
        let targetWidthPx = Int(CGFloat(width) * dotsPerMM)
        let targetHeightPx = Int(CGFloat(height) * dotsPerMM)
        
        guard let scaledImage = scaleImage(image, toWidth: targetWidthPx, height: targetHeightPx),
              let cgImage = scaledImage.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            print("❌ Не удалось масштабировать изображение")
            return
        }
        
        guard let bitmapData = imageProcess(cgImage: cgImage, threshold: 128) else {
            print("❌ Не удалось обработать изображение")
            return
        }
        
        let compressedData = compressBitmapData(bitmapData) ?? bitmapData
        
        guard let commands = buildPrintCommands(imageWidth: cgImage.width, imageHeight: cgImage.height, bitmapData: compressedData, density: density) else {
            print("❌ Не удалось создать команды")
            return
        }
        
        for _ in 1...copies {
            bluetoothManager.sendData(commands)
        }
        
        print("✅ Изображение напечатано")
    }
    
    private func scaleImage(_ image: NSImage, toWidth width: Int, height: Int) -> NSImage? {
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
        
        NSColor.white.setFill()
        NSRect(origin: .zero, size: targetSize).fill()
        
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
    
    private func imageProcess(cgImage: CGImage, threshold: Int) -> Data? {
        let width = cgImage.width
        let height = cgImage.height
        let widthBytes = (width + 7) / 8
        let totalBytes = widthBytes * height
        
        var bitmapData = Data(count: totalBytes)
        
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        var pixelData = [UInt8](repeating: 0, count: width * height * 4)
        
        guard let context = CGContext(
            data: &pixelData,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return nil
        }
        
        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        
        bitmapData.withUnsafeMutableBytes { ptr in
            guard let baseAddress = ptr.baseAddress else { return }
            let bytes = baseAddress.assumingMemoryBound(to: UInt8.self)
            
            for y in 0..<height {
                for x in 0..<width {
                    let pixelIndex = (y * width + x) * 4
                    let brightness = (Int(pixelData[pixelIndex]) + Int(pixelData[pixelIndex + 1]) + Int(pixelData[pixelIndex + 2])) / 3
                    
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
    
    private func compressBitmapData(_ data: Data) -> Data? {
        return data.withUnsafeBytes { (sourcePtr: UnsafeRawBufferPointer) -> Data? in
            guard let sourceAddress = sourcePtr.baseAddress else { return nil }
            
            let sourceSize = data.count
            let destSize = sourceSize + sourceSize / 1000 + 12
            var destBuffer = Data(count: destSize)
            
            let compressedSize = destBuffer.withUnsafeMutableBytes { (destPtr: UnsafeMutableRawBufferPointer) -> Int in
                guard let destAddress = destPtr.baseAddress else { return 0 }
                
                var stream = z_stream()
                stream.next_in = UnsafeMutablePointer(mutating: sourceAddress.assumingMemoryBound(to: UInt8.self))
                stream.avail_in = uInt(sourceSize)
                stream.next_out = destAddress.assumingMemoryBound(to: UInt8.self)
                stream.avail_out = uInt(destSize)
                
                deflateInit2_(&stream, Z_DEFAULT_COMPRESSION, Z_DEFLATED, 10, 8, Z_DEFAULT_STRATEGY, ZLIB_VERSION, Int32(MemoryLayout<z_stream>.size))
                
                let result = deflate(&stream, Z_FINISH)
                let size = destSize - Int(stream.avail_out)
                
                deflateEnd(&stream)
                
                return result == Z_STREAM_END ? size : 0
            }
            
            if compressedSize > 0 && compressedSize < destSize {
                return destBuffer.prefix(compressedSize)
            }
            return nil
        }
    }
    
    private func buildPrintCommands(imageWidth: Int, imageHeight: Int, bitmapData: Data, density: Int) -> Data? {
        var commands = Data()
        
        let densityValue: UInt8
        switch density {
        case 1: densityValue = 3
        case 3: densityValue = 14
        default: densityValue = 8
        }
        
        commands.append(contentsOf: [0x1F, 0x70, 0x02, densityValue])
        commands.append(Data(repeating: 0x00, count: 12))
        commands.append(contentsOf: [0x1F, 0xC0, 0x01, 0x00])
        commands.append(contentsOf: [0x1F, 0x11, 0x51, 0x00, 0x00])
        
        let widthBytes = (imageWidth + 7) / 8
        commands.append(contentsOf: [0x1F, 0x10, UInt8((widthBytes >> 8) & 0xFF), UInt8(widthBytes & 0xFF), UInt8((imageHeight >> 8) & 0xFF), UInt8(imageHeight & 0xFF)])
        commands.append(UInt8((bitmapData.count >> 24) & 0xFF))
        commands.append(UInt8((bitmapData.count >> 16) & 0xFF))
        commands.append(UInt8((bitmapData.count >> 8) & 0xFF))
        commands.append(UInt8(bitmapData.count & 0xFF))
        commands.append(bitmapData)
        
        commands.append(contentsOf: [0x1F, 0x12, 0x20, 0x00])
        commands.append(contentsOf: [0x1F, 0xC0, 0x01, 0x01])
        commands.append(contentsOf: [0x1F, 0x11, 0x50, 0x00, 0x00])
        
        return commands
    }
}
