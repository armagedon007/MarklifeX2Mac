# Руководство по миграции с Android на macOS

## Обзор

Этот документ описывает процесс портирования функциональности из Android приложения Marklife в нативное macOS приложение.

## Архитектурные различия

### Android
```
Activity/Fragment → ViewModel → Repository → Data Source
     ↓                  ↓
   View              LiveData
```

### macOS (SwiftUI)
```
View → ObservableObject → Service → Data Source
 ↓           ↓
@State    @Published
```

## Соответствие компонентов

### 1. UI Layer

#### Android (XML + Kotlin)
```kotlin
// activity_home.xml
<LinearLayout>
    <TextView android:text="@string/title" />
    <Button android:onClick="onButtonClick" />
</LinearLayout>

// HomeActivity.kt
class HomeActivity : AppCompatActivity() {
    private lateinit var binding: ActivityHomeBinding
    
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        binding = ActivityHomeBinding.inflate(layoutInflater)
        setContentView(binding.root)
    }
}
```

#### macOS (SwiftUI)
```swift
struct HomeView: View {
    @State private var title = "Title"
    
    var body: some View {
        VStack {
            Text(title)
            Button("Click") {
                onButtonClick()
            }
        }
    }
}
```

### 2. State Management

#### Android (ViewModel + LiveData)
```kotlin
class HomeViewModel : ViewModel() {
    private val _labels = MutableLiveData<List<Label>>()
    val labels: LiveData<List<Label>> = _labels
    
    fun loadLabels() {
        viewModelScope.launch {
            _labels.value = repository.getLabels()
        }
    }
}
```

#### macOS (ObservableObject + Combine)
```swift
class AppState: ObservableObject {
    @Published var labels: [Label] = []
    
    func loadLabels() {
        Task {
            labels = await repository.getLabels()
        }
    }
}
```

### 3. Bluetooth

#### Android (Bluetooth Classic)
```kotlin
class BluetoothManager {
    private val bluetoothAdapter = BluetoothAdapter.getDefaultAdapter()
    
    fun connect(device: BluetoothDevice) {
        val socket = device.createRfcommSocketToServiceRecord(uuid)
        socket.connect()
        outputStream = socket.outputStream
    }
    
    fun sendData(data: ByteArray) {
        outputStream.write(data)
    }
}
```

#### macOS (CoreBluetooth - BLE)
```swift
class BluetoothManager: NSObject, CBCentralManagerDelegate {
    private var centralManager: CBCentralManager!
    
    func connect(to peripheral: CBPeripheral) {
        centralManager.connect(peripheral, options: nil)
    }
    
    func sendData(_ data: Data) {
        peripheral.writeValue(data, for: characteristic, type: .withResponse)
    }
}
```

### 4. Навигация

#### Android (Intent)
```kotlin
val intent = Intent(this, EditorActivity::class.java)
intent.putExtra("label_id", labelId)
startActivity(intent)
```

#### macOS (NavigationStack)
```swift
NavigationStack {
    NavigationLink("Open Editor", value: labelId)
}
.navigationDestination(for: UUID.self) { labelId in
    EditorView(labelId: labelId)
}
```

### 5. Хранение данных

#### Android (SharedPreferences)
```kotlin
val prefs = getSharedPreferences("settings", Context.MODE_PRIVATE)
prefs.edit().putString("key", "value").apply()
val value = prefs.getString("key", "default")
```

#### macOS (UserDefaults)
```swift
@AppStorage("key") private var value = "default"
// или
UserDefaults.standard.set("value", forKey: "key")
let value = UserDefaults.standard.string(forKey: "key")
```

## Портирование ключевых модулей

### 1. Bluetooth модуль

**Android код:**
```kotlin
// com/feioou/deliprint/yxq/bluetooth/MyBleWrapperCallback.kt
class MyBleWrapperCallback : BleWrapperCallback {
    override fun onDeviceFound(device: BluetoothDevice) {
        // Обработка найденного устройства
    }
    
    override fun onConnected() {
        // Подключено
    }
}
```

**macOS эквивалент:**
```swift
// BluetoothManager.swift
extension BluetoothManager: CBCentralManagerDelegate {
    func centralManager(_ central: CBCentralManager, 
                       didDiscover peripheral: CBPeripheral,
                       advertisementData: [String : Any],
                       rssi RSSI: NSNumber) {
        // Обработка найденного устройства
    }
    
    func centralManager(_ central: CBCentralManager,
                       didConnect peripheral: CBPeripheral) {
        // Подключено
    }
}
```

### 2. Редактор этикеток

**Android код:**
```kotlin
// com/feioou/deliprint/yxq/editor/LabelEditorActivity.kt
class LabelEditorActivity : BaseActivity() {
    private val stickers = mutableListOf<Sticker>()
    
    fun addTextSticker(text: String) {
        val sticker = TextSticker(text, x, y, width, height)
        stickers.add(sticker)
        invalidate()
    }
}
```

**macOS эквивалент:**
```swift
// EditorView.swift
struct EditorView: View {
    @State private var stickers: [Sticker] = []
    
    func addTextSticker(text: String) {
        let sticker = Sticker.text(TextSticker(
            text: text, x: x, y: y, width: width, height: height
        ))
        stickers.append(sticker)
    }
}
```

### 3. Печать

**Android код:**
```kotlin
// com/feioou/deliprint/yxq/print/PrintEngine.kt
class PrintEngine {
    fun print(label: Label, settings: PrintSettings) {
        val bitmap = renderLabelToBitmap(label)
        val commands = convertToTSPL(bitmap, settings)
        bluetoothManager.sendData(commands)
    }
}
```

**macOS эквивалент:**
```swift
// PrintEngine.swift
class PrintEngine {
    func print(label: Label, settings: PrintSettings) async throws {
        let bitmap = try renderLabelToBitmap(label: label)
        let commands = try convertToTSPLCommands(bitmap: bitmap, settings: settings)
        bluetoothManager.sendData(commands)
    }
}
```

## Специфичные для macOS особенности

### 1. Меню приложения

```swift
@main
struct MarklifeMacApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .commands {
            CommandGroup(replacing: .newItem) {
                Button("New Label") {
                    // Создать новую этикетку
                }
                .keyboardShortcut("n", modifiers: .command)
            }
        }
    }
}
```

### 2. Настройки приложения

```swift
Settings {
    SettingsView()
}
```

### 3. Drag & Drop

```swift
.onDrop(of: [.image], isTargeted: nil) { providers in
    providers.first?.loadDataRepresentation(forTypeIdentifier: "public.image") { data, error in
        if let data = data, let image = NSImage(data: data) {
            // Добавить изображение
        }
    }
    return true
}
```

### 4. Контекстное меню

```swift
.contextMenu {
    Button("Copy") { }
    Button("Paste") { }
    Divider()
    Button("Delete") { }
}
```

## Миграция данных

### Формат файлов

Android использует JSON для сохранения этикеток. Можно использовать тот же формат:

```swift
struct Label: Codable {
    // Поля совпадают с Android версией
}

// Сохранение
let encoder = JSONEncoder()
let data = try encoder.encode(label)
try data.write(to: fileURL)

// Загрузка
let data = try Data(contentsOf: fileURL)
let decoder = JSONDecoder()
let label = try decoder.decode(Label.self, from: data)
```

## Тестирование портированного кода

### 1. Unit тесты

```swift
class PrintEngineTests: XCTestCase {
    func testTSPLGeneration() {
        let label = Label(name: "Test", width: 40, height: 30)
        let engine = PrintEngine(bluetoothManager: mockBT)
        
        XCTAssertNoThrow(try engine.print(label: label, settings: .default))
    }
}
```

### 2. UI тесты

```swift
class EditorUITests: XCTestCase {
    func testAddTextSticker() {
        let app = XCUIApplication()
        app.launch()
        
        app.buttons["Text"].click()
        XCTAssertTrue(app.staticTexts["Text"].exists)
    }
}
```

## Чек-лист миграции

### Базовая функциональность
- [ ] Создание этикеток
- [ ] Редактирование стикеров
- [ ] Сохранение/загрузка
- [ ] Bluetooth подключение
- [ ] Печать

### Продвинутые функции
- [ ] Шаблоны
- [ ] QR-коды и штрих-коды
- [ ] Импорт изображений
- [ ] OCR (опционально)
- [ ] Облачная синхронизация

### UI/UX
- [ ] Адаптация под macOS дизайн
- [ ] Keyboard shortcuts
- [ ] Drag & Drop
- [ ] Контекстные меню
- [ ] Touch Bar поддержка (опционально)

### Производительность
- [ ] Оптимизация рендеринга
- [ ] Асинхронная загрузка
- [ ] Кэширование
- [ ] Управление памятью

## Полезные ресурсы

- [SwiftUI Documentation](https://developer.apple.com/documentation/swiftui)
- [CoreBluetooth Guide](https://developer.apple.com/documentation/corebluetooth)
- [Human Interface Guidelines](https://developer.apple.com/design/human-interface-guidelines/macos)
- [Migrating from UIKit to SwiftUI](https://developer.apple.com/tutorials/swiftui)

## Известные проблемы и решения

### 1. Bluetooth Classic → BLE
**Проблема:** Android использует Bluetooth Classic, macOS поддерживает только BLE.
**Решение:** Убедиться, что принтеры поддерживают BLE, или использовать USB/Network.

### 2. Canvas рендеринг
**Проблема:** Разные API для рисования.
**Решение:** Использовать CoreGraphics для рендеринга, затем конвертировать в SwiftUI Image.

### 3. Разрешения
**Проблема:** macOS требует явного запроса разрешений.
**Решение:** Добавить описания в Info.plist и запрашивать разрешения перед использованием.

## Заключение

Портирование требует переосмысления архитектуры под macOS парадигмы, но основная бизнес-логика может быть сохранена. Используйте этот гайд как отправную точку и адаптируйте под конкретные нужды проекта.
