# Marklife Printer Core

Библиотека для печати на принтерах Marklife X2 BLE.

## Возможности

- Конвертация изображений в команды принтера X2 BLE (протокол 8)
- Автоматическое масштабирование под размер этикетки
- Сжатие данных (zlib с windowBits=10)
- Поддержка различных плотностей печати

## Использование

```swift
import MarklifePrinterCore

// Создать команды печати из изображения
let image = NSImage(named: "label")!
let commands = MarklifePrintEngine.generatePrintCommands(
    image: image,
    width: 40,      // ширина этикетки в мм
    height: 30,     // высота этикетки в мм
    density: 2      // плотность печати (1-3)
)

// Отправить команды на принтер через Bluetooth
if let commands = commands {
    // Отправка через CoreBluetooth или другой транспорт
    sendToPrinter(commands)
}
```

## Протокол X2 BLE

Последовательность команд:

1. **Set Density** (`0x1F 0x70 0x02 <density>`) - установка плотности печати
2. **Wakeup** (12 нулевых байт) - пробуждение принтера
3. **Enable Printer** (`0x1F 0xC0 0x01 0x00`) - включение принтера
4. **Adjust Position** (`0x1F 0x11 0x51 0x00 0x00`) - позиционирование перед печатью
5. **Bitmap Data** (`0x1F 0x10 ...`) - данные изображения (сжатые)
6. **Printer Location** (`0x1F 0x12 0x20 0x00`) - протяжка бумаги
7. **Stop Command** (`0x1F 0xC0 0x01 0x01`) - остановка принтера
8. **Adjust Position** (`0x1F 0x11 0x50 0x00 0x00`) - финальное позиционирование

## Формат Bitmap

- Width в заголовке указывается в БАЙТАХ (40 байт = 320 пикселей)
- Height указывается в линиях (240 линий)
- Данные сжимаются zlib с windowBits=10 (окно 1024 байта)
- Формат: монохромный bitmap, 1 бит на пиксель

## Требования

- macOS 10.15+
- Swift 5.0+
- zlib (системная библиотека)

## Интеграция

Эта библиотека может использоваться:

1. В приложении Marklife Mac (текущее использование)
2. В CUPS фильтре для системной печати
3. В DriverKit extension для полной интеграции с macOS

## Лицензия

Proprietary
