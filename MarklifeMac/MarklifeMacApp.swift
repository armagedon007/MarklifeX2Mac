import SwiftUI

@main
struct MarklifeMacApp: App {
    @StateObject private var appState = AppState()
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    init() {
        // Передаем appState в AppDelegate через UserDefaults (временное решение)
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(appState)
                .frame(minWidth: 1024, minHeight: 768)
                .onAppear {
                    appDelegate.appState = appState
                }
        }
        
        Settings {
            SettingsView()
                .environmentObject(appState)
        }
    }
}

class AppDelegate: NSObject, NSApplicationDelegate {
    var appState: AppState?
    
    func applicationWillTerminate(_ notification: Notification) {
        NSLog("🔴 Приложение закрывается, отключаюсь от принтера...")
        appState?.bluetoothManager.disconnect()
        NSLog("✅ Отключение завершено")
    }
}
