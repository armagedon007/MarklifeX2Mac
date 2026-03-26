import SwiftUI
import PDFKit

struct PrintPreviewView: View {
    @Environment(\.dismiss) var dismiss
    @EnvironmentObject var appState: AppState
    
    let contentType: ContentType
    let image: NSImage?
    let pdfURL: URL?
    
    @State private var paperWidth: Double = 40
    @State private var paperHeight: Double = 30
    @State private var density: Int = 3
    @State private var copies: Int = 1
    @State private var isPrinting = false
    @State private var showCropTool = true  // Сразу показываем обрезку
    @State private var cropRect: CGRect?
    @State private var croppedImage: NSImage?
    @State private var processedImage: NSImage?  // Черно-белое изображение для превью
    @State private var showAlert = false
    @State private var alertMessage = ""
    
    enum ContentType {
        case image
        case pdf
    }
    
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text(contentType == .pdf ? "Печать PDF" : "Печать изображения")
                    .font(.largeTitle)
                    .fontWeight(.bold)
                
                Spacer()
                
                Button("Закрыть") {
                    dismiss()
                }
            }
            .padding()
            
            Divider()
            
            HStack(spacing: 0) {
                VStack {
                    if contentType == .pdf {
                        if let url = pdfURL {
                            Text("PDF: \(url.lastPathComponent)")
                                .font(.caption)
                                .padding(.top)
                            
                            PDFPreview(url: url)
                                .frame(minWidth: 400, minHeight: 500)
                                .padding()
                                .id(url)
                        }
                    } else {
                        VStack {
                            if let img = processedImage {
                                // Показываем черно-белое превью после обрезки
                                Text("Изображение: \(Int(img.size.width))×\(Int(img.size.height)) px")
                                    .font(.caption)
                                    .padding(.top)
                                
                                ScrollView {
                                    Image(nsImage: img)
                                        .resizable()
                                        .aspectRatio(contentMode: .fit)
                                        .padding()
                                }
                                
                                Button("Изменить обрезку") {
                                    showCropTool = true
                                    processedImage = nil
                                }
                                .padding()
                            } else if let originalImage = image {
                                // Показываем инструмент обрезки
                                VStack(spacing: 0) {
                                    // Кнопки СВЕРХУ
                                    HStack(spacing: 12) {
                                        Button("✓ Применить обрезку") {
                                            applyCropAndProcess()
                                        }
                                        .buttonStyle(.borderedProminent)
                                        .controlSize(.large)
                                        
                                        Button("Выбрать всё изображение") {
                                            cropRect = CGRect(x: 0, y: 0, width: 1, height: 1)
                                            applyCropAndProcess()
                                        }
                                        .controlSize(.large)
                                    }
                                    .padding()
                                    
                                    Text("Выберите область для печати")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    
                                    if showCropTool {
                                        ImageCropView(image: originalImage, cropRect: $cropRect)
                                            .frame(minWidth: 400, minHeight: 500)
                                            .padding()
                                    } else {
                                        ScrollView {
                                            Image(nsImage: originalImage)
                                                .resizable()
                                                .aspectRatio(contentMode: .fit)
                                                .padding()
                                        }
                                    }
                                }
                            } else {
                                Text("Изображение не загружено")
                                    .foregroundColor(.secondary)
                                    .padding()
                            }
                        }
                    }
                }
                .frame(maxWidth: .infinity)
                
                Divider()
                
                VStack(alignment: .leading, spacing: 20) {
                    Text("Настройки печати")
                        .font(.headline)
                    
                    VStack(alignment: .leading) {
                        Text("Размер этикетки")
                        HStack {
                            TextField("Ширина", value: $paperWidth, format: .number)
                                .frame(width: 80)
                            Text("×")
                            TextField("Высота", value: $paperHeight, format: .number)
                                .frame(width: 80)
                            Text("мм")
                        }
                        
                        // Быстрые кнопки размеров
                        HStack(spacing: 8) {
                            Button("40×30") {
                                paperWidth = 40
                                paperHeight = 30
                            }
                            .buttonStyle(.bordered)
                            
                            Button("50×30") {
                                paperWidth = 50
                                paperHeight = 30
                            }
                            .buttonStyle(.bordered)
                            
                            Button("60×40") {
                                paperWidth = 60
                                paperHeight = 40
                            }
                            .buttonStyle(.bordered)
                        }
                        .padding(.top, 4)
                    }
                    
                    Divider()
                    
                    VStack(alignment: .leading) {
                        Text("Плотность: \(density)")
                        Slider(value: Binding(get: { Double(density) }, set: { density = Int($0) }), in: 1...5, step: 1)
                    }
                    
                    Divider()
                    
                    VStack(alignment: .leading) {
                        Text("Копий: \(copies)")
                        HStack {
                            Button("-") { if copies > 1 { copies -= 1 } }
                            Text("\(copies)")
                            Button("+") { if copies < 99 { copies += 1 } }
                        }
                    }
                    
                    Spacer()
                    
                    if let device = appState.connectedDevice {
                        Text("✅ \(device.name)")
                            .foregroundColor(.green)
                    } else {
                        Text("⚠️ Принтер не подключен")
                            .foregroundColor(.orange)
                    }
                    
                    Button {
                        testPrint()
                    } label: {
                        Text(isPrinting ? "Печать..." : "Печать")
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(appState.connectedDevice != nil ? Color.blue : Color.gray)
                            .foregroundColor(.white)
                            .cornerRadius(8)
                    }
                    .buttonStyle(.plain)
                    .disabled(appState.connectedDevice == nil || isPrinting)
                    .onAppear {
                        print("🔵 Кнопка печати: disabled = \(appState.connectedDevice == nil || isPrinting)")
                        print("   connectedDevice = \(appState.connectedDevice?.name ?? "nil")")
                    }
                }
                .padding()
                .frame(width: 280)
            }
        }
        .frame(minWidth: 900, minHeight: 600)
        .alert("Отладка", isPresented: $showAlert) {
            Button("OK") {}
        } message: {
            Text(alertMessage)
        }
        .onAppear {
            // Инициализируем cropRect для изображений
            if contentType == .image && cropRect == nil {
                cropRect = CGRect(x: 0.1, y: 0.1, width: 0.8, height: 0.8)
            }
        }
    }
    
    private func applyCropAndProcess() {
        guard let img = image else { return }
        
        // Обрезаем изображение
        let finalImage: NSImage
        if let rect = cropRect, rect != CGRect(x: 0, y: 0, width: 1, height: 1) {
            let cropRect = CGRect(
                x: img.size.width * rect.origin.x,
                y: img.size.height * rect.origin.y,
                width: img.size.width * rect.width,
                height: img.size.height * rect.height
            )
            if let cgImage = img.cgImage(forProposedRect: nil, context: nil, hints: nil),
               let cropped = cgImage.cropping(to: cropRect) {
                finalImage = NSImage(cgImage: cropped, size: NSSize(width: cropRect.width, height: cropRect.height))
            } else {
                finalImage = img
            }
        } else {
            finalImage = img
        }
        
        // Конвертируем в черно-белое
        if let bwImage = convertToBlackAndWhite(finalImage) {
            croppedImage = finalImage
            processedImage = bwImage
            showCropTool = false
        }
    }
    
    private func convertToBlackAndWhite(_ image: NSImage) -> NSImage? {
        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            return nil
        }
        
        let width = cgImage.width
        let height = cgImage.height
        
        // Создаем контекст для чтения пикселей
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
        
        // Конвертируем в черно-белое (порог 128)
        for i in stride(from: 0, to: pixelData.count, by: 4) {
            let r = Int(pixelData[i])
            let g = Int(pixelData[i + 1])
            let b = Int(pixelData[i + 2])
            let brightness = (r + g + b) / 3
            
            let bw: UInt8 = brightness < 128 ? 0 : 255
            pixelData[i] = bw
            pixelData[i + 1] = bw
            pixelData[i + 2] = bw
        }
        
        // Создаем новое изображение
        guard let newContext = CGContext(
            data: &pixelData,
            width: width,
            height: height,
            bitsPerComponent: bitsPerComponent,
            bytesPerRow: bytesPerRow,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ), let newCGImage = newContext.makeImage() else {
            return nil
        }
        
        return NSImage(cgImage: newCGImage, size: NSSize(width: width, height: height))
    }
    
    private func applyCrop() {
        guard let img = image, let rect = cropRect else { return }
        let cropRect = CGRect(
            x: img.size.width * rect.origin.x,
            y: img.size.height * rect.origin.y,
            width: img.size.width * rect.width,
            height: img.size.height * rect.height
        )
        if let cgImage = img.cgImage(forProposedRect: nil, context: nil, hints: nil),
           let cropped = cgImage.cropping(to: cropRect) {
            croppedImage = NSImage(cgImage: cropped, size: NSSize(width: cropRect.width, height: cropRect.height))
            showCropTool = false
        }
    }
    
    private func testPrint() {
        NSLog("🔴 testPrint() вызван")
        
        guard appState.connectedDevice != nil else {
            NSLog("❌ Устройство не подключено")
            alertMessage = "❌ Принтер не подключен"
            showAlert = true
            return
        }
        
        guard appState.bluetoothManager.isConnected else {
            NSLog("❌ Bluetooth не подключен")
            alertMessage = "❌ Bluetooth не готов"
            showAlert = true
            return
        }
        
        isPrinting = true
        
        let printEngine = PrintEngine(bluetoothManager: appState.bluetoothManager)
        
        if contentType == .image {
            if let img = croppedImage ?? image {
                NSLog("📷 Печать изображения: %dx%d", Int(img.size.width), Int(img.size.height))
                printEngine.printImage(img, width: Int(paperWidth), height: Int(paperHeight), density: density, copies: copies)
                alertMessage = "✅ Изображение отправлено на печать"
            } else {
                NSLog("❌ Изображение отсутствует")
                alertMessage = "❌ Изображение отсутствует"
            }
        } else if contentType == .pdf {
            if let url = pdfURL {
                NSLog("📄 Печать PDF: %@", url.lastPathComponent)
                printEngine.printPDF(url, width: Int(paperWidth), height: Int(paperHeight), density: density, copies: copies)
                alertMessage = "✅ PDF отправлен на печать"
            } else {
                NSLog("❌ PDF URL отсутствует")
                alertMessage = "❌ PDF отсутствует"
            }
        }
        
        showAlert = true
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            self.isPrinting = false
        }
    }
}

struct PDFPreview: NSViewRepresentable {
    let url: URL
    
    func makeNSView(context: Context) -> PDFView {
        let pdfView = PDFView()
        pdfView.autoScales = true
        pdfView.displayMode = .singlePage
        pdfView.backgroundColor = .white
        
        return pdfView
    }
    
    func updateNSView(_ nsView: PDFView, context: Context) {
        // Загружаем PDF при каждом обновлении
        if nsView.document?.documentURL != url {
            if let document = PDFDocument(url: url) {
                nsView.document = document
                if document.pageCount > 0 {
                    nsView.go(to: document.page(at: 0)!)
                }
                // Принудительно обновляем
                DispatchQueue.main.async {
                    nsView.layoutDocumentView()
                    nsView.needsDisplay = true
                }
            }
        }
    }
}
