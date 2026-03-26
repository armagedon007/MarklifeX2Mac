import Foundation
import Combine

class AppState: ObservableObject {
    static let shared = AppState()
    
    @Published var isConnected = false
    @Published var connectedDevice: PrinterDevice?
    @Published var bluetoothManager = BluetoothManager()
    
    init() {
        // Подписываемся на изменения подключения
        bluetoothManager.$connectedDevice
            .sink { [weak self] device in
                self?.connectedDevice = device
                self?.isConnected = device != nil
                
                // Отправляем уведомление при изменении состояния подключения
                NotificationCenter.default.post(name: NSNotification.Name("ConnectionStateChanged"), object: nil)
            }
            .store(in: &cancellables)
        
        // Автоподключение при запуске
        if let lastDeviceUUID = UserDefaults.standard.string(forKey: "lastConnectedDeviceUUID") {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
                // Автоподключение будет реализовано позже
                print("🔄 Попытка автоподключения к \(lastDeviceUUID)")
            }
        }
    }
    
    private var cancellables = Set<AnyCancellable>()
}
