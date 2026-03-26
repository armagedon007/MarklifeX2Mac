import SwiftUI
import AppKit

@main
struct MarklifePrintServiceApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var appState = AppState.shared
    
    var body: some Scene {
        // Пустое окно - приложение работает только в трее
        Settings {
            EmptyView()
        }
    }
}

class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    var statusItem: NSStatusItem?
    var menu: NSMenu?
    var devicesWindow: NSWindow?
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Скрываем из Dock
        NSApp.setActivationPolicy(.accessory)
        
        // Создаём иконку в трее
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        
        if let button = statusItem?.button {
            // Устанавливаем иконку принтера
            button.image = NSImage(systemSymbolName: "printer.fill", accessibilityDescription: "Marklife Printer")
            button.imagePosition = .imageLeading
        }
        
        // Создаём меню
        menu = NSMenu()
        statusItem?.menu = menu
        
        // Запускаем XPC сервис
        PrintServiceXPC.shared.start()
        
        // Обновляем меню и иконку
        updateMenu()
        updateStatusIcon()
        
        // Подписываемся на изменения состояния
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(updateMenu),
            name: NSNotification.Name("ConnectionStateChanged"),
            object: nil
        )
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(updateStatusIcon),
            name: NSNotification.Name("ConnectionStateChanged"),
            object: nil
        )
        
        print("✅ Marklife Print Service запущен")
    }
    
    @objc func updateStatusIcon() {
        guard let button = statusItem?.button else { return }
        
        let appState = AppState.shared
        
        // Создаём составное изображение: иконка принтера + цветной индикатор + процент заряда
        let printerImage = NSImage(systemSymbolName: "printer.fill", accessibilityDescription: "Marklife Printer")!
        
        // Вычисляем ширину в зависимости от наличия процента
        var width: CGFloat = 32
        if appState.isConnected, let battery = appState.connectedDevice?.batteryLevel {
            let batteryText = "\(battery)%"
            let textWidth = (batteryText as NSString).size(withAttributes: [
                .font: NSFont.systemFont(ofSize: 9)
            ]).width
            width = 32 + textWidth + 2
        }
        
        let size = NSSize(width: width, height: 18)
        
        let combinedImage = NSImage(size: size)
        combinedImage.lockFocus()
        
        // Рисуем иконку принтера
        printerImage.draw(in: NSRect(x: 0, y: 0, width: 18, height: 18))
        
        // Рисуем цветной кружок справа
        let circleColor: NSColor = appState.isConnected ? .systemGreen : .systemRed
        circleColor.setFill()
        
        let circlePath = NSBezierPath(ovalIn: NSRect(x: 20, y: 5, width: 8, height: 8))
        circlePath.fill()
        
        // Рисуем процент заряда если подключен
        if appState.isConnected, let battery = appState.connectedDevice?.batteryLevel {
            let batteryText = "\(battery)%"
            let attributes: [NSAttributedString.Key: Any] = [
                .font: NSFont.systemFont(ofSize: 9),
                .foregroundColor: NSColor.labelColor
            ]
            
            let textSize = (batteryText as NSString).size(withAttributes: attributes)
            let textRect = NSRect(x: 30, y: 4, width: textSize.width, height: textSize.height)
            
            (batteryText as NSString).draw(in: textRect, withAttributes: attributes)
        }
        
        combinedImage.unlockFocus()
        combinedImage.isTemplate = false
        
        button.image = combinedImage
    }
    
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        // НЕ завершаем приложение при закрытии последнего окна
        return false
    }
    
    @objc func updateMenu() {
        guard let menu = menu else { return }
        menu.removeAllItems()
        
        let appState = AppState.shared
        
        // Заголовок
        let titleItem = NSMenuItem(title: "Marklife Print Service", action: nil, keyEquivalent: "")
        titleItem.isEnabled = false
        menu.addItem(titleItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // Статус подключения с кружком и процентом заряда
        let statusItem = NSMenuItem()
        statusItem.action = #selector(doNothing)  // Добавляем пустой action чтобы пункт был активным
        statusItem.target = self
        
        if appState.isConnected, let device = appState.connectedDevice {
            let batteryInfo = device.batteryLevel != nil ? " (\(device.batteryLevel!)%)" : ""
            
            // Создаём attributed string для зелёного кружка
            let attributedTitle = NSMutableAttributedString()
            let greenCircle = NSAttributedString(string: "● ", attributes: [
                .foregroundColor: NSColor.systemGreen,
                .font: NSFont.menuFont(ofSize: 14)
            ])
            let deviceName = NSAttributedString(string: "\(device.name)\(batteryInfo)", attributes: [
                .font: NSFont.menuFont(ofSize: 13)
            ])
            attributedTitle.append(greenCircle)
            attributedTitle.append(deviceName)
            statusItem.attributedTitle = attributedTitle
        } else {
            // Создаём attributed string для красного кружка
            let attributedTitle = NSMutableAttributedString()
            let redCircle = NSAttributedString(string: "● ", attributes: [
                .foregroundColor: NSColor.systemRed,
                .font: NSFont.menuFont(ofSize: 14)
            ])
            let noDevice = NSAttributedString(string: "Нет устройства", attributes: [
                .font: NSFont.menuFont(ofSize: 13)
            ])
            attributedTitle.append(redCircle)
            attributedTitle.append(noDevice)
            statusItem.attributedTitle = attributedTitle
        }
        
        menu.addItem(statusItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // Настройки принтера - всегда доступны
        let settingsItem = NSMenuItem(title: "Настройки принтера...", action: #selector(showDevices), keyEquivalent: "")
        settingsItem.target = self
        menu.addItem(settingsItem)
        
        menu.addItem(NSMenuItem.separator())
        
        // Выход
        let quitItem = NSMenuItem(title: "Выйти", action: #selector(quit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)
    }
    
    @objc func doNothing() {
        // Пустой метод для активации пункта меню
    }
    
    @objc func showDevices() {
        // Если окно уже открыто - просто показываем его
        if let window = devicesWindow, window.isVisible {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }
        
        // Создаём новое окно
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 600, height: 700),
            styleMask: [.titled, .closable],  // Только заголовок и кнопка закрытия
            backing: .buffered,
            defer: false
        )
        window.title = "Настройки принтера"
        window.center()
        window.delegate = self
        window.level = .normal  // Окно не поверх других
        window.isReleasedWhenClosed = false  // НЕ освобождаем окно при закрытии
        
        // Убираем кнопки minimize и zoom
        window.standardWindowButton(.miniaturizeButton)?.isHidden = true
        window.standardWindowButton(.zoomButton)?.isHidden = true
        
        window.contentView = NSHostingView(rootView: DevicesView().environmentObject(AppState.shared))
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        
        devicesWindow = window
    }
    
    func windowShouldClose(_ sender: NSWindow) -> Bool {
        // Просто скрываем окно вместо закрытия
        sender.orderOut(nil)
        return false
    }
    
    func windowWillClose(_ notification: Notification) {
        // Этот метод не будет вызван из-за windowShouldClose возвращающего false
        // Но оставим на всякий случай
        if let window = notification.object as? NSWindow, window == devicesWindow {
            // Отменяем запрос параметров
            AppState.shared.bluetoothManager.cancelParameterRequest()
        }
    }
    
    @objc func disconnect() {
        AppState.shared.bluetoothManager.disconnect()
        updateMenu()
    }
    
    @objc func quit() {
        // Отправляем DISCONNECT агенту перед выходом
        PrintServiceXPC.shared.sendDisconnectToAgent()
        NSApp.terminate(nil)
    }
}
