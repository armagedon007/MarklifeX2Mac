# Структура проекта Marklife macOS

## Обзор

Нативное macOS приложение для создания и печати этикеток, портированное с Android версии Marklife V3.6.0.

## Структура директорий

```
MarklifeMac/
├── MarklifeMac/                    # Основное приложение
│   ├── MarklifeMacApp.swift       # Точка входа
│   ├── Core/                       # Ядро приложения
│   │   └── AppState.swift         # Глобальное состояние
│   ├── Models/                     # Модели данных
│   │   ├── Label.swift            # Модель этикетки
│   │   ├── PrinterDevice.swift    # Модель принтера
│   │   └── Stickers/              # Типы стикеров
│   ├── Views/                      # UI компоненты
│   │   ├── ContentView.swift      # Главный view
│   │   ├── HomeView.swift         # Домашний экран
│   │   ├── EditorView.swift       # Редактор этикеток
│   │   ├── TemplatesView.swift    # Шаблоны
│   │   ├── DevicesView.swift      # Управление устройствами
│   │   └── SettingsView.swift     # Настройки
│   ├── Bluetooth/                  # Bluetooth модуль
│   │   └── BluetoothManager.swift # Менеджер BLE
│   ├── Print/                      # Модуль печати
│   │   ├── PrintEngine.swift      # Движок печати
│   │   ├── TSPLGenerator.swift    # Генератор TSPL команд
│   │   └── BitmapConverter.swift  # Конвертер изображений
│   ├── Utils/                      # Утилиты
│   │   ├── FileManager+.swift     # Расширения FileManager
│   │   └── Image+.swift           # Расширения Image
│   └── Resources/                  # Ресурсы
│       ├── Assets.xcassets        # Изображения и иконки
│       └── Localizable.strings    # Локализация
│
├── Driver/                         # Драйвер печати (будущее)
│   ├── DRIVER_PLAN.md             # План разработки драйвера
│   ├── MarklifePrinterDriver/     # DriverKit extension
│   ├── PPD/                       # PPD файлы
│   └── Installer/                 # Установщик
│
├── Tests/                          # Тесты
│   ├── UnitTests/
│   └── UITests/
│
└── README.md                       # Документация
```

## Ключевые компоненты

### 1. AppState (Core/AppState.swift)
Центральное хранилище состояния приложения:
- Текущая этикетка
- Список этикеток
- Подключенное устройство
- Шаблоны

### 2. Models
**Label.swift** - Модель этикетки с стикерами
**PrinterDevice.swift** - Модель принтера
**Sticker** - Enum для разных типов стикеров:
- TextSticker
- ImageSticker
- QRCodeSticker
- BarcodeSticker
- ShapeSticker
- LineSticker

### 3. BluetoothManager
Управление Bluetooth подключениями:
- Сканирование устройств
- Подключение/отключение
- Отправка данных
- Обработка статуса

### 4. PrintEngine
Конвертация этикеток в команды принтера:
- Рендеринг в bitmap
- Генерация TSPL команд
- Отправка на принтер
- Управление очередью печати

### 5. Views
SwiftUI интерфейс:
- **HomeView** - Главный экран с быстрыми действиями
- **EditorView** - Редактор этикеток с холстом
- **TemplatesView** - Библиотека шаблонов
- **DevicesView** - Управление принтерами
- **SettingsView** - Настройки приложения

## Зависимости

### Системные фреймворки
- SwiftUI - UI
- Combine - Реактивное программирование
- CoreBluetooth - Bluetooth
- CoreGraphics - Графика
- AppKit - macOS специфичные функции

### Внешние (планируется)
- CoreImage - Обработка изображений
- Vision - OCR (опционально)

## Сборка проекта

### Требования
- macOS 13.0+
- Xcode 15.0+
- Swift 5.9+

### Команды

```bash
# Открыть проект
open MarklifeMac.xcodeproj

# Сборка из командной строки
xcodebuild -project MarklifeMac.xcodeproj \
           -scheme MarklifeMac \
           -configuration Release \
           build

# Запуск тестов
xcodebuild test -project MarklifeMac.xcodeproj \
                -scheme MarklifeMac \
                -destination 'platform=macOS'
```

## Конфигурация Xcode проекта

### Info.plist ключи

```xml
<key>NSBluetoothAlwaysUsageDescription</key>
<string>Marklife needs Bluetooth access to connect to label printers</string>

<key>NSBluetoothPeripheralUsageDescription</key>
<string>Marklife needs Bluetooth access to connect to label printers</string>

<key>LSMinimumSystemVersion</key>
<string>13.0</string>
```

### Capabilities
- Bluetooth
- File Access (User Selected Files)
- Network (для облачных шаблонов)

### Build Settings
- Deployment Target: macOS 13.0
- Swift Language Version: 5.9
- Enable Hardened Runtime: Yes
- Code Signing: Development/Distribution

## Портирование из Android

### Соответствие компонентов

| Android | macOS |
|---------|-------|
| Activity | View |
| Fragment | View |
| ViewModel | ObservableObject |
| LiveData | @Published |
| Room Database | CoreData / UserDefaults |
| Bluetooth Classic | CoreBluetooth (BLE) |
| Canvas | CoreGraphics |
| RecyclerView | List / LazyVGrid |

### Основные изменения

1. **UI Framework**: XML layouts → SwiftUI
2. **Bluetooth**: Classic → BLE (CoreBluetooth)
3. **Lifecycle**: Activity lifecycle → View lifecycle
4. **Navigation**: Intent → NavigationStack
5. **Storage**: SharedPreferences → UserDefaults
6. **Async**: Coroutines → async/await

## Следующие шаги

### Фаза 1: MVP (2-3 недели)
- [x] Базовая структура проекта
- [x] Модели данных
- [x] Bluetooth менеджер
- [x] Базовый UI
- [ ] Простой редактор
- [ ] Базовая печать

### Фаза 2: Полный функционал (4-6 недель)
- [ ] Продвинутый редактор
- [ ] Шаблоны
- [ ] Облачная синхронизация
- [ ] OCR
- [ ] Импорт/экспорт

### Фаза 3: Драйвер (6-8 недель)
- [ ] DriverKit extension
- [ ] PPD файлы
- [ ] Системная интеграция
- [ ] Тестирование

### Фаза 4: Полировка (2-3 недели)
- [ ] Оптимизация
- [ ] Локализация
- [ ] Документация
- [ ] App Store подготовка

## Тестирование

### Unit Tests
```swift
// Пример теста
class LabelTests: XCTestCase {
    func testAddSticker() {
        var label = Label(name: "Test", width: 40, height: 30)
        let sticker = Sticker.text(TextSticker(...))
        label.addSticker(sticker)
        XCTAssertEqual(label.stickers.count, 1)
    }
}
```

### UI Tests
```swift
class MarklifeMacUITests: XCTestCase {
    func testCreateNewLabel() {
        let app = XCUIApplication()
        app.launch()
        app.buttons["New Label"].click()
        XCTAssertTrue(app.staticTexts["Editor"].exists)
    }
}
```

## Распространение

### Варианты
1. **Mac App Store** - Требует подписку Apple Developer
2. **Direct Download** - Требует notarization
3. **Homebrew** - Для разработчиков

### Подготовка к релизу
```bash
# Архивирование
xcodebuild archive -project MarklifeMac.xcodeproj \
                   -scheme MarklifeMac \
                   -archivePath MarklifeMac.xcarchive

# Экспорт
xcodebuild -exportArchive \
           -archivePath MarklifeMac.xcarchive \
           -exportPath Release \
           -exportOptionsPlist ExportOptions.plist

# Notarization
xcrun notarytool submit MarklifeMac.zip \
                       --apple-id "your@email.com" \
                       --team-id "TEAM_ID" \
                       --wait
```

## Поддержка

### Логирование
```swift
import os.log

let logger = Logger(subsystem: "com.marklife.mac", category: "bluetooth")
logger.info("Device connected: \(device.name)")
logger.error("Failed to connect: \(error.localizedDescription)")
```

### Crash Reporting
- Интеграция с Crashlytics или Sentry
- Автоматическая отправка отчетов

## Лицензия

Определяется владельцем оригинального Android приложения.
