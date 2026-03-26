# Исправление проблемы с обновлением статуса при отключении принтера

## Проблема

При отключении Bluetooth-принтера статус не обновлялся в меню и на иконке в трее. Иконка продолжала показывать синий индикатор (подключено) и процент заряда батареи, хотя принтер был уже отключен.

## Причина

Проблема была в том, что при отключении принтера не отправлялось уведомление `ConnectionStateChanged`, которое необходимо для обновления UI в `AppDelegate`.

### Детали проблемы:

1. **В `BluetoothManager.swift`:**
   - Метод `disconnect()` вызывал `cancelPeripheralConnection()`, но не отправлял уведомление
   - Метод `centralManager(_:didDisconnectPeripheral:error:)` обновлял внутреннее состояние, но **не отправлял уведомление** `ConnectionStateChanged`

2. **В `AppState.swift`:**
   - Состояние обновлялось через Combine (`@Published`), но это не триггерило обновление меню в `AppDelegate`
   - `AppDelegate` подписан на `NotificationCenter` уведомления, а не на Combine publishers

3. **В `MarklifePrintServiceApp.swift`:**
   - `AppDelegate` подписывается на уведомление `ConnectionStateChanged` для обновления меню и иконки
   - Без этого уведомления методы `updateMenu()` и `updateStatusIcon()` не вызывались

## Решение

### 1. Исправлен `BluetoothManager.swift`

**Изменение в методе `disconnect()`:**
```swift
func disconnect() {
    guard let peripheral = connectedPeripheral, let centralManager = centralManager else { return }
    print("Disconnecting from \(peripheral.name ?? "device")")
    
    // НЕ очищаем lastConnectedDeviceUUID - оставляем для автоподключения
    
    centralManager.cancelPeripheralConnection(peripheral)
    
    // Уведомление будет отправлено в didDisconnectPeripheral
}
```

**Изменение в методе `centralManager(_:didDisconnectPeripheral:error:)`:**
```swift
func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
    if let error = error {
        print("❌ Disconnected from \(peripheral.name ?? "device") with error: \(error.localizedDescription)")
    } else {
        print("Disconnected from \(peripheral.name ?? "device")")
    }
    
    connectedPeripheral = nil
    writeCharacteristic = nil
    connectedDevice = nil
    
    if let index = discoveredDevices.firstIndex(where: { $0.address == peripheral.identifier.uuidString }) {
        discoveredDevices[index].status = .disconnected
    }
    
    // ✅ ДОБАВЛЕНО: Уведомляем об изменении состояния подключения
    DispatchQueue.main.async {
        NotificationCenter.default.post(name: NSNotification.Name("ConnectionStateChanged"), object: nil)
    }
}
```

### 2. Улучшен `AppState.swift`

Добавлена отправка уведомления при изменении состояния подключения через Combine:

```swift
private init() {
    // Подписываемся на изменения подключения
    bluetoothManager.$connectedDevice
        .sink { [weak self] device in
            self?.connectedDevice = device
            self?.isConnected = device != nil
            
            // ✅ ДОБАВЛЕНО: Отправляем уведомление при изменении состояния подключения
            NotificationCenter.default.post(name: NSNotification.Name("ConnectionStateChanged"), object: nil)
        }
        .store(in: &cancellables)
    
    // ...
}
```

## Результат

Теперь при отключении принтера:

1. ✅ **Иконка в трее** обновляется и показывает красный индикатор
2. ✅ **Процент заряда** исчезает с иконки
3. ✅ **Меню** обновляется и показывает "● Нет устройства" с красным кружком
4. ✅ **Статус** корректно отображается во всех частях приложения

## Тестирование

Для проверки исправления:

1. Запустите приложение
2. Подключитесь к принтеру через меню "Настройки принтера"
3. Убедитесь, что иконка показывает синий индикатор и процент заряда
4. Отключите принтер (выключите его или нажмите "Отключить" в настройках)
5. Проверьте, что:
   - Иконка в трее изменилась на красный индикатор
   - Процент заряда исчез
   - В меню отображается "● Нет устройства" с красным кружком

## Файлы изменены

- `MarklifeMac/MarklifePrintService/Bluetooth/BluetoothManager.swift`
- `MarklifeMac/MarklifePrintService/Core/AppState.swift`

## Дата исправления

25.03.2026
