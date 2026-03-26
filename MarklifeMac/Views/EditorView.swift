import SwiftUI

struct EditorView: View {
    @EnvironmentObject var appState: AppState
    @State private var selectedSticker: Sticker?
    @State private var showingToolbar = true
    @State private var showingPDFPicker = false
    
    var body: some View {
        HStack(spacing: 0) {
            // Панель инструментов слева
            if showingToolbar {
                ToolbarView(onAddSticker: addSticker, onPrintPDF: { showingPDFPicker = true })
                    .frame(width: 250)
                    .background(Color(NSColor.controlBackgroundColor))
            }
            
            // Холст редактора
            CanvasView(
                label: $appState.currentLabel,
                selectedSticker: $selectedSticker
            )
            
            // Панель свойств справа
            if let sticker = selectedSticker {
                PropertiesView(sticker: .constant(sticker))
                    .frame(width: 250)
                    .background(Color(NSColor.controlBackgroundColor))
            }
        }
        .toolbar {
            ToolbarItemGroup {
                Button(action: { showingToolbar.toggle() }) {
                    Image(systemName: "sidebar.left")
                }
                
                Divider()
                
                Button(action: saveLabel) {
                    SwiftUI.Label("Save", systemImage: "square.and.arrow.down")
                }
                
                Button(action: printLabel) {
                    SwiftUI.Label("Print", systemImage: "printer")
                }
                .disabled(appState.connectedDevice == nil)
                
                Button(action: { showingPDFPicker = true }) {
                    SwiftUI.Label("Print PDF", systemImage: "doc.text")
                }
                .disabled(appState.connectedDevice == nil)
            }
        }
        .fileImporter(
            isPresented: $showingPDFPicker,
            allowedContentTypes: [.pdf],
            allowsMultipleSelection: false
        ) { result in
            switch result {
            case .success(let urls):
                if let url = urls.first {
                    printPDF(url: url)
                }
            case .failure(let error):
                NSLog("❌ Ошибка выбора PDF: %@", error.localizedDescription)
            }
        }
    }
    
    private func addSticker(_ type: StickerType) {
        guard var label = appState.currentLabel else { return }
        
        let newSticker: Sticker
        
        switch type {
        case .text:
            newSticker = .text(TextSticker(
                id: UUID(),
                x: 10, y: 10,
                width: 50, height: 10,
                rotation: 0,
                text: "Text",
                fontName: "Helvetica",
                fontSize: 12,
                isBold: false,
                isItalic: false,
                alignment: .left
            ))
        case .qrCode:
            newSticker = .qrCode(QRCodeSticker(
                id: UUID(),
                x: 10, y: 10,
                width: 20, height: 20,
                rotation: 0,
                content: "https://example.com",
                errorCorrection: .medium
            ))
        case .barcode:
            newSticker = .barcode(BarcodeSticker(
                id: UUID(),
                x: 10, y: 10,
                width: 40, height: 15,
                rotation: 0,
                content: "1234567890",
                format: .code128
            ))
        case .shape:
            newSticker = .shape(ShapeSticker(
                id: UUID(),
                x: 10, y: 10,
                width: 20, height: 20,
                rotation: 0,
                shape: .rectangle,
                filled: false,
                strokeWidth: 1
            ))
        case .line:
            newSticker = .line(LineSticker(
                id: UUID(),
                x: 10, y: 10,
                width: 30, height: 0,
                rotation: 0,
                strokeWidth: 1,
                style: .solid
            ))
        }
        
        label.addSticker(newSticker)
        appState.currentLabel = label
    }
    
    private func saveLabel() {
        guard let label = appState.currentLabel else { return }
        appState.saveLabel(label)
    }
    
    private func printLabel() {
        // TODO: Открыть диалог печати
    }
    
    private func printPDF(url: URL) {
        NSLog("📄 Выбран PDF для печати: %@", url.lastPathComponent)
        
        guard let device = appState.connectedDevice else {
            NSLog("❌ Принтер не подключен")
            return
        }
        
        // Получаем доступ к файлу (для sandboxed приложений)
        guard url.startAccessingSecurityScopedResource() else {
            NSLog("❌ Нет доступа к файлу")
            return
        }
        defer {
            url.stopAccessingSecurityScopedResource()
        }
        
        // Параметры печати (можно сделать настраиваемыми)
        let width = 40  // мм
        let height = 30 // мм
        let density = 2 // плотность
        let copies = 1  // количество копий
        
        NSLog("🖨️ Начало печати PDF")
        NSLog("   Размер этикетки: %dx%d мм", width, height)
        
        // Печатаем в фоновом потоке
        DispatchQueue.global(qos: .userInitiated).async {
            let printEngine = PrintEngine(bluetoothManager: appState.bluetoothManager)
            printEngine.printPDF(url, width: width, height: height, density: density, copies: copies)
            
            DispatchQueue.main.async {
                NSLog("✅ Печать PDF завершена")
            }
        }
    }
}

enum StickerType {
    case text, qrCode, barcode, shape, line
}

struct ToolbarView: View {
    let onAddSticker: (StickerType) -> Void
    let onPrintPDF: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Tools")
                .font(.headline)
                .padding(.horizontal)
            
            ScrollView {
                VStack(spacing: 8) {
                    // Кнопка печати PDF
                    ToolButton(icon: "doc.text", title: "Print PDF") {
                        onPrintPDF()
                    }
                    
                    Divider()
                        .padding(.vertical, 4)
                    
                    ToolButton(icon: "textformat", title: "Text") {
                        onAddSticker(.text)
                    }
                    
                    ToolButton(icon: "qrcode", title: "QR Code") {
                        onAddSticker(.qrCode)
                    }
                    
                    ToolButton(icon: "barcode", title: "Barcode") {
                        onAddSticker(.barcode)
                    }
                    
                    ToolButton(icon: "square", title: "Shape") {
                        onAddSticker(.shape)
                    }
                    
                    ToolButton(icon: "line.diagonal", title: "Line") {
                        onAddSticker(.line)
                    }
                }
                .padding(.horizontal)
            }
        }
        .padding(.vertical)
    }
}

struct ToolButton: View {
    let icon: String
    let title: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                Image(systemName: icon)
                    .frame(width: 24)
                Text(title)
                Spacer()
            }
            .padding()
            .background(Color(NSColor.controlBackgroundColor))
            .cornerRadius(8)
        }
        .buttonStyle(.plain)
    }
}

struct CanvasView: View {
    @Binding var label: Label?
    @Binding var selectedSticker: Sticker?
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Фон холста
                Color.white
                
                if let label = label {
                    // Сетка
                    GridPattern()
                        .stroke(Color.gray.opacity(0.2), lineWidth: 0.5)
                    
                    // Стикеры
                    ForEach(label.stickers.indices, id: \.self) { index in
                        StickerView(sticker: label.stickers[index])
                            .onTapGesture {
                                selectedSticker = label.stickers[index]
                            }
                    }
                } else {
                    Text("No label selected")
                        .foregroundColor(.secondary)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .border(Color.gray.opacity(0.3))
        }
        .padding()
    }
}

struct GridPattern: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let spacing: CGFloat = 20
        
        // Вертикальные линии
        for x in stride(from: 0, through: rect.width, by: spacing) {
            path.move(to: CGPoint(x: x, y: 0))
            path.addLine(to: CGPoint(x: x, y: rect.height))
        }
        
        // Горизонтальные линии
        for y in stride(from: 0, through: rect.height, by: spacing) {
            path.move(to: CGPoint(x: 0, y: y))
            path.addLine(to: CGPoint(x: rect.width, y: y))
        }
        
        return path
    }
}

struct StickerView: View {
    let sticker: Sticker
    
    var body: some View {
        Group {
            switch sticker {
            case .text(let textSticker):
                Text(textSticker.text)
                    .font(.system(size: textSticker.fontSize))
                    .position(x: textSticker.x, y: textSticker.y)
            case .qrCode:
                Rectangle()
                    .fill(Color.black)
                    .frame(width: 50, height: 50)
            case .barcode:
                Rectangle()
                    .fill(Color.black)
                    .frame(width: 100, height: 30)
            case .shape:
                Rectangle()
                    .stroke(Color.black, lineWidth: 1)
                    .frame(width: 50, height: 50)
            case .line:
                Rectangle()
                    .fill(Color.black)
                    .frame(width: 100, height: 2)
            case .image:
                Rectangle()
                    .fill(Color.gray)
                    .frame(width: 50, height: 50)
            }
        }
    }
}

struct PropertiesView: View {
    @Binding var sticker: Sticker
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Properties")
                .font(.headline)
            
            // TODO: Свойства в зависимости от типа стикера
            
            Spacer()
        }
        .padding()
    }
}

#Preview {
    EditorView()
        .environmentObject(AppState())
}
