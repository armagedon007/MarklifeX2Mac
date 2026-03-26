# Начало работы с Marklife macOS

## Быстрый старт

### 1. Создание Xcode проекта

```bash
# Создайте новый проект в Xcode
# File → New → Project → macOS → App
# Product Name: MarklifeMac
# Interface: SwiftUI
# Language: Swift
# Minimum Deployment: macOS 13.0
```

### 2. Структура файлов

Скопируйте созданные файлы в проект:

```
MarklifeMac/
├── MarklifeMacApp.swift          # Уже создан
├── Core/
│   └── AppState.swift            # ✓ Создан
├── Models/
│   ├── Label.swift               # ✓ Создан
│   └── PrinterDevice.swift       # ✓ Создан
├── Bluetooth/
│   └── BluetoothManager.swift    # ✓ Создан
├── Print/
│   └── PrintEngine.swift         # ✓ Создан
└── Views/
    ├── ContentView.swift         # ✓ Создан
    ├── HomeView.swift            # ✓ Создан
    ├── EditorView.swift          # ✓ Создан
    ├── TemplatesView.swift       # ✓ Создан
    ├── DevicesView.swift         # ✓ Создан
    └── SettingsView.swift        # ✓ Создан
```

### 3. Настройка Info.plist

Добавьте необходимые разрешения:

```xml
<key>NSBluetoothAlwaysUsageDescription</key>
<string>Marklife needs Bluetooth to connect to label printers</string>

<key>NSBluetoothPeripheralUsageDescription</key>
<string>Marklife needs Bluetooth to discover and connect to printers</string>

<key>LSMinimumSystemVersion</key>
<string>13.0</string>
```

### 4. Настройка Capabilities

В Xcode:
1. Выберите проект в навигаторе
2. Перейдите на вкладку "Signing & Capabilities"
3. Добавьте:
   - Bluetooth
   - File Access (User Selected Files)

### 5. Первый запуск

```bash
# Откройте проект
open MarklifeMac.xcodeproj

# Или соберите из командной строки
xcodebuild -project MarklifeMac.xcodeproj \
           -scheme MarklifeMac \
           -configuration Debug \
           build
```

## Пошаговая разработка

### Шаг 1: Базовый UI (День 1)

1. Запустите приложение
2. Проверьте навигацию между экранами
3. Убедитесь, что все View отображаются

**Ожидаемый результат:**
- Боковая панель с навигацией
- Главный экран с карточками быстрых действий
- Переключение между экранами

### Шаг 2: Модели данных (День 1-2)

1. Создайте тестовую этикетку:

```swift
let testLabel = Label(
    name: "Test Label",
    width: 40,
    height: 30,
    stickers: [
        .text(TextSticker(
            id: UUID(),
            x: 10, y: 10,
            width: 30, height: 10,
            rotation: 0,
            text: "Hello World",
            fontName: "Helvetica",
            fontSize: 12,
            isBold: false,
            isItalic: false,
            alignment: .left
        ))
    ]
)
```

2. Добавьте в AppState
3. Проверьте отображение в списке

### Шаг 3: Bluetooth (День 2-3)

1. Включите Bluetooth на Mac
2. Запустите сканирование
3. Проверьте обнаружение устройств

**Тестирование без принтера:**

```swift
// Добавьте mock устройства для тестирования
let mockDevice = PrinterDevice(
    id: UUID(),
    name: "Mock Printer",
    address: "00:00:00:00:00:00",
    connectionType: .bluetooth,
    status: .disconnected
)
```

### Шаг 4: Редактор (День 3-5)

1. Откройте редактор
2. Добавьте текстовый стикер
3. Попробуйте перемещение (TODO: реализовать drag)
4. Измените свойства

**Следующие улучшения:**
- Drag & Drop для стикеров
- Изменение размера
- Поворот
- Выравнивание

### Шаг 5: Печать (День 5-7)

1. Подключите принтер (или используйте mock)
2. Создайте простую этикетку
3. Попробуйте печать

**Отладка печати:**

```swift
// Добавьте логирование в PrintEngine
print("Rendering label: \(label.name)")
print("Bitmap size: \(bitmap.size)")
print("TSPL commands length: \(commands.count) bytes")
```

## Разработка драйвера (Опционально)

### Требования

1. **Apple Developer Account** ($99/год)
2. **Xcode 15+**
3. **macOS 13+**

### Создание DriverKit Extension

```bash
# В Xcode:
# File → New → Target → DriverKit → System Extension
# Product Name: MarklifePrinterDriver
```

### Базовая структура драйвера

```cpp
// MarklifePrinterDriver.cpp
#include <DriverKit/IOService.h>
#include <USBDriverKit/IOUSBHostDevice.h>

class MarklifePrinterDriver : public IOService {
public:
    virtual bool init() override;
    virtual kern_return_t Start(IOService* provider) override;
    virtual kern_return_t Stop(IOService* provider) override;
};
```

### Тестирование драйвера

```bash
# Установка extension
sudo systemextensionsctl install /path/to/MarklifePrinterDriver.dext

# Просмотр логов
log stream --predicate 'subsystem == "com.marklife.driver"'

# Удаление extension
sudo systemextensionsctl uninstall TEAM_ID com.marklife.driver
```

## Отладка

### Общие проблемы

#### 1. Bluetooth не работает

**Проверка:**
```swift
if CBCentralManager.authorization == .denied {
    print("Bluetooth access denied")
}
```

**Решение:**
- Проверьте Info.plist
- Откройте System Settings → Privacy & Security → Bluetooth
- Разрешите доступ для приложения

#### 2. Приложение крашится при запуске

**Проверка:**
```bash
# Просмотр crash логов
open ~/Library/Logs/DiagnosticReports/
```

**Решение:**
- Проверьте force unwrapping (!)
- Используйте guard/if let
- Добавьте try-catch блоки

#### 3. UI не обновляется

**Проверка:**
```swift
// Убедитесь что изменения на главном потоке
DispatchQueue.main.async {
    self.labels.append(newLabel)
}
```

**Решение:**
- Используйте @Published для ObservableObject
- Проверьте @State/@Binding
- Используйте Task для async операций

### Инструменты отладки

#### Xcode Debugger

```swift
// Breakpoint
print("Debug: \(variable)")

// LLDB команды
po variable
p variable
```

#### Instruments

```bash
# Профилирование
# Product → Profile (⌘I)
# Выберите инструмент:
# - Time Profiler (производительность)
# - Allocations (память)
# - Leaks (утечки памяти)
```

#### Console.app

```bash
# Просмотр системных логов
open /Applications/Utilities/Console.app

# Фильтр по subsystem
subsystem:com.marklife.mac
```

## Следующие шаги

### Краткосрочные (1-2 недели)

1. **Улучшить редактор**
   - Drag & Drop стикеров
   - Изменение размера
   - Поворот
   - Выравнивание

2. **Добавить больше типов стикеров**
   - QR-коды (используйте CoreImage)
   - Штрих-коды
   - Изображения

3. **Реализовать сохранение**
   - Сохранение в файлы
   - Автосохранение
   - История изменений

### Среднесрочные (1-2 месяца)

1. **Шаблоны**
   - Локальные шаблоны
   - Облачные шаблоны
   - Импорт/экспорт

2. **Печать**
   - Очередь печати
   - Предпросмотр
   - Настройки качества

3. **Интеграция**
   - Импорт из Excel
   - Импорт из CSV
   - Экспорт в PDF

### Долгосрочные (3-6 месяцев)

1. **Драйвер печати**
   - DriverKit extension
   - PPD файлы
   - Системная интеграция

2. **Дополнительные функции**
   - OCR
   - AI генерация
   - Пакетная печать

3. **Распространение**
   - Mac App Store
   - Notarization
   - Автообновления

## Полезные команды

```bash
# Очистка build
xcodebuild clean

# Сборка для релиза
xcodebuild -configuration Release

# Создание архива
xcodebuild archive -scheme MarklifeMac

# Просмотр симуляторов
xcrun simctl list

# Установка на устройство
xcodebuild -destination 'platform=macOS' install
```

## Ресурсы

### Документация
- [SwiftUI Tutorials](https://developer.apple.com/tutorials/swiftui)
- [CoreBluetooth Guide](https://developer.apple.com/documentation/corebluetooth)
- [DriverKit Documentation](https://developer.apple.com/documentation/driverkit)

### Сообщество
- [Swift Forums](https://forums.swift.org)
- [Stack Overflow](https://stackoverflow.com/questions/tagged/swiftui)
- [Reddit r/SwiftUI](https://reddit.com/r/SwiftUI)

### Инструменты
- [SF Symbols](https://developer.apple.com/sf-symbols/) - Иконки
- [Figma](https://figma.com) - Дизайн
- [Postman](https://postman.com) - API тестирование

## Поддержка

Если возникли проблемы:

1. Проверьте логи в Console.app
2. Используйте Xcode Debugger
3. Поищите в документации Apple
4. Задайте вопрос на Stack Overflow

## Заключение

Вы создали базовую структуру нативного macOS приложения для печати этикеток! 

Следующие шаги:
1. Запустите приложение
2. Протестируйте базовую функциональность
3. Начните с улучшения редактора
4. Постепенно добавляйте новые функции

Удачи в разработке! 🚀
