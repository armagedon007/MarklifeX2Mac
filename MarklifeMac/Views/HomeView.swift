import SwiftUI
import UniformTypeIdentifiers

struct HomeView: View {
    @EnvironmentObject var appState: AppState
    @State private var showingTemplates = false
    @State private var showingDevices = false
    @State private var selectedImage: NSImage?
    @State private var selectedPDF: URL?
    @State private var showingPrintPreview = false
    @State private var previewContentType: PrintPreviewView.ContentType = .pdf
    @State private var isLoadingPreview = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Заголовок
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Marklife")
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    
                    Text("Печать этикеток")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                // Статус подключения принтера
                if let device = appState.connectedDevice {
                    HStack(spacing: 8) {
                        Circle()
                            .fill(Color.green)
                            .frame(width: 8, height: 8)
                        Text(device.name)
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.green.opacity(0.1))
                    .cornerRadius(8)
                } else {
                    Button {
                        showingDevices = true
                    } label: {
                        HStack(spacing: 8) {
                            Circle()
                                .fill(Color.gray)
                                .frame(width: 8, height: 8)
                            Text("Принтер не подключен")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.gray.opacity(0.1))
                        .cornerRadius(8)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding()
            
            Divider()
            
            // Три варианта печати
            ScrollView {
                VStack(spacing: 20) {
                    // 1. Шаблоны
                    Button {
                        NSLog("🔵 Нажата кнопка Шаблоны")
                        showingTemplates = true
                    } label: {
                        PrintOptionCard(
                            icon: "square.grid.2x2.fill",
                            title: "Шаблоны",
                            description: "Выберите готовый шаблон для печати",
                            color: .green
                        )
                    }
                    .buttonStyle(.plain)
                    
                    // 2. Печать изображения
                    Button {
                        NSLog("🟢 Нажата кнопка Печать изображения")
                        openImagePicker()
                    } label: {
                        PrintOptionCard(
                            icon: "photo.fill",
                            title: "Печать изображения",
                            description: "Выберите изображение с диска",
                            color: .green
                        )
                    }
                    .buttonStyle(.plain)
                    
                    // 3. Печать PDF
                    Button {
                        NSLog("🟠 Нажата кнопка Печать PDF")
                        openPDFPicker()
                    } label: {
                        PrintOptionCard(
                            icon: "doc.fill",
                            title: "Печать PDF",
                            description: "Выберите PDF файл для печати",
                            color: .orange
                        )
                    }
                    .buttonStyle(.plain)
                    
                    // 4. Подключение принтера
                    Button {
                        NSLog("🟣 Нажата кнопка Подключение принтера")
                        showingDevices = true
                    } label: {
                        PrintOptionCard(
                            icon: "printer.fill",
                            title: "Подключение принтера",
                            description: "Найти и подключить Bluetooth принтер",
                            color: .purple
                        )
                    }
                    .buttonStyle(.plain)
                }
                .padding()
            }
        }
        .sheet(isPresented: $showingTemplates) {
            TemplatesView()
        }
        .sheet(isPresented: $showingDevices) {
            DevicesView()
        }
        .onChange(of: showingPrintPreview) { newValue in
            if newValue {
                openPrintPreviewWindow()
            }
        }
    }
    
    private func openPrintPreviewWindow() {
        let previewView = PrintPreviewView(
            contentType: previewContentType,
            image: selectedImage,
            pdfURL: selectedPDF
        )
        .environmentObject(appState)
        
        let hostingController = NSHostingController(rootView: previewView)
        
        let window = NSWindow(contentViewController: hostingController)
        window.title = previewContentType == .pdf ? "Печать PDF" : "Печать изображения"
        window.setContentSize(NSSize(width: 900, height: 600))
        window.styleMask = [.titled, .closable, .resizable]
        window.center()
        window.makeKeyAndOrderFront(nil)
        
        // Сбрасываем флаг
        DispatchQueue.main.async {
            self.showingPrintPreview = false
        }
    }
    
    private func openImagePicker() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowedContentTypes = [.image, .png, .jpeg, .heic]
        panel.message = "Выберите изображение для печати"
        
        panel.begin { response in
            if response == .OK, let url = panel.url {
                NSLog("✅ Выбрано изображение: %@", url.lastPathComponent)
                
                do {
                    let imageData = try Data(contentsOf: url)
                    NSLog("✅ Изображение прочитано: %ld байт", imageData.count)
                    
                    if let image = NSImage(data: imageData) {
                        NSLog("✅ NSImage создан: %.0fx%.0f", image.size.width, image.size.height)
                        
                        // Сначала устанавливаем данные
                        self.selectedImage = image
                        self.selectedPDF = nil
                        self.previewContentType = .image
                        
                        // Потом с задержкой открываем sheet
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                            self.showingPrintPreview = true
                        }
                    } else {
                        NSLog("❌ Не удалось создать NSImage")
                    }
                } catch {
                    NSLog("❌ Ошибка чтения изображения: %@", error.localizedDescription)
                }
            }
        }
    }
    
    private func openPDFPicker() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowedContentTypes = [.pdf]
        panel.message = "Выберите PDF файл для печати"
        
        panel.begin { response in
            if response == .OK, let url = panel.url {
                NSLog("✅ Выбран PDF: %@", url.lastPathComponent)
                
                do {
                    let pdfData = try Data(contentsOf: url)
                    NSLog("✅ PDF прочитан: %ld байт", pdfData.count)
                    
                    let tempDir = FileManager.default.temporaryDirectory
                    let tempURL = tempDir.appendingPathComponent("preview_\(UUID().uuidString).pdf")
                    try pdfData.write(to: tempURL)
                    NSLog("✅ PDF сохранен: %@", tempURL.path)
                    
                    // Сначала устанавливаем данные
                    self.selectedPDF = tempURL
                    self.selectedImage = nil
                    self.previewContentType = .pdf
                    
                    // Потом с задержкой открываем sheet
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                        self.showingPrintPreview = true
                    }
                } catch {
                    NSLog("❌ Ошибка чтения PDF: %@", error.localizedDescription)
                }
            }
        }
    }
}

struct PrintOptionCard: View {
    let icon: String
    let title: String
    let description: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 20) {
            // Иконка
            ZStack {
                RoundedRectangle(cornerRadius: 16)
                    .fill(color.opacity(0.15))
                    .frame(width: 80, height: 80)
                
                Image(systemName: icon)
                    .font(.system(size: 36))
                    .foregroundColor(color)
            }
            
            // Текст
            VStack(alignment: .leading, spacing: 8) {
                Text(title)
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
                
                Text(description)
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.leading)
            }
            
            Spacer()
            
            // Стрелка
            Image(systemName: "chevron.right")
                .font(.title3)
                .foregroundColor(.secondary)
        }
        .padding(20)
        .background(Color(NSColor.controlBackgroundColor))
        .cornerRadius(16)
        .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 2)
    }
}

#Preview {
    HomeView()
        .environmentObject(AppState())
}
