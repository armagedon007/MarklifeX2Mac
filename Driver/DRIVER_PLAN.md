# План разработки драйвера печати для macOS

## Обзор

Драйвер печати позволит интегрировать принтеры этикеток в системный диалог печати macOS, обеспечивая бесшовную работу с любыми приложениями.

## Технологии

### DriverKit (рекомендуется для macOS 10.15+)
- Современный фреймворк для разработки драйверов
- Работает в user space (безопаснее)
- Не требует отключения SIP
- Поддержка App Store

### CUPS (альтернатива)
- Традиционный подход
- Больше контроля
- Требует установки с правами администратора

## Архитектура DriverKit драйвера

```
┌─────────────────────────────────────┐
│   macOS Printing System             │
│   (PrintCore, CUPS)                 │
└──────────────┬──────────────────────┘
               │
┌──────────────▼──────────────────────┐
│   DriverKit Extension               │
│   - IOUSBHostDevice                 │
│   - IOBluetoothDevice               │
│   - Print Job Processing            │
└──────────────┬──────────────────────┘
               │
┌──────────────▼──────────────────────┐
│   Hardware (Printer)                │
│   - USB                             │
│   - Bluetooth                       │
│   - Network                         │
└─────────────────────────────────────┘
```

## Этапы разработки

### Этап 1: Базовая структура (1-2 недели)
- [ ] Создать DriverKit extension
- [ ] Настроить entitlements и provisioning
- [ ] Реализовать базовый IOService
- [ ] Добавить поддержку USB устройств

### Этап 2: Протокол печати (2-3 недели)
- [ ] Реализовать TSPL/ESC/POS команды
- [ ] Конвертация PDF/Raster в команды принтера
- [ ] Обработка очереди печати
- [ ] Управление статусом принтера

### Этап 3: Bluetooth поддержка (1-2 недели)
- [ ] Добавить IOBluetoothDevice
- [ ] Реализовать BLE коммуникацию
- [ ] Обработка переподключений

### Этап 4: PPD файлы (1 неделя)
- [ ] Создать PPD (PostScript Printer Description) файлы
- [ ] Определить возможности принтера
- [ ] Настройки бумаги и качества

### Этап 5: Тестирование и отладка (2-3 недели)
- [ ] Тестирование на разных версиях macOS
- [ ] Проверка совместимости с приложениями
- [ ] Оптимизация производительности
- [ ] Обработка ошибок

## Структура файлов

```
MarklifeMac/
├── Driver/
│   ├── MarklifePrinterDriver/
│   │   ├── Info.plist
│   │   ├── MarklifePrinterDriver.cpp
│   │   ├── MarklifePrinterDriver.h
│   │   ├── PrintJobProcessor.cpp
│   │   ├── PrintJobProcessor.h
│   │   ├── TSPLCommandGenerator.cpp
│   │   └── TSPLCommandGenerator.h
│   ├── PPD/
│   │   ├── Marklife-D110.ppd
│   │   ├── Marklife-B21.ppd
│   │   └── Marklife-Generic.ppd
│   └── Installer/
│       └── install.sh
```

## Ключевые компоненты

### 1. DriverKit Extension

```cpp
class MarklifePrinterDriver : public IOService {
public:
    virtual bool init() override;
    virtual kern_return_t Start(IOService* provider) override;
    virtual kern_return_t Stop(IOService* provider) override;
    
    // Обработка заданий печати
    kern_return_t ProcessPrintJob(IOMemoryDescriptor* jobData);
    
    // Управление устройством
    kern_return_t OpenDevice();
    kern_return_t CloseDevice();
    kern_return_t SendData(const uint8_t* data, size_t length);
    
private:
    IOUSBHostDevice* m_usbDevice;
    IOBluetoothDevice* m_btDevice;
};
```

### 2. Print Job Processor

```cpp
class PrintJobProcessor {
public:
    // Конвертация PDF в команды принтера
    std::vector<uint8_t> ConvertPDFToTSPL(
        const uint8_t* pdfData,
        size_t length,
        const PrintSettings& settings
    );
    
    // Конвертация растрового изображения
    std::vector<uint8_t> ConvertRasterToTSPL(
        const uint8_t* rasterData,
        size_t width,
        size_t height,
        const PrintSettings& settings
    );
    
private:
    TSPLCommandGenerator m_commandGenerator;
};
```

### 3. TSPL Command Generator

```cpp
class TSPLCommandGenerator {
public:
    // Генерация команд
    std::string GenerateSizeCommand(int width, int height);
    std::string GenerateGapCommand(int gap);
    std::string GenerateDensityCommand(int density);
    std::string GenerateBitmapCommand(
        const uint8_t* bitmap,
        int x, int y,
        int width, int height
    );
    std::string GeneratePrintCommand(int copies);
};
```

## PPD файл (пример)

```ppd
*PPD-Adobe: "4.3"
*FormatVersion: "4.3"
*FileVersion: "1.0"
*LanguageVersion: English
*LanguageEncoding: ISOLatin1
*PCFileName: "MARKLIFE.PPD"
*Manufacturer: "Marklife"
*Product: "(Marklife Label Printer)"
*ModelName: "Marklife D110"
*ShortNickName: "Marklife D110"
*NickName: "Marklife D110"

*% Paper sizes
*OpenUI *PageSize: PickOne
*DefaultPageSize: 40x30mm
*PageSize 40x30mm/40x30mm: ""
*PageSize 50x30mm/50x30mm: ""
*PageSize 60x40mm/60x40mm: ""
*CloseUI: *PageSize

*% Print density
*OpenUI *PrintDensity: PickOne
*DefaultPrintDensity: Medium
*PrintDensity Light/Light: ""
*PrintDensity Medium/Medium: ""
*PrintDensity Dark/Dark: ""
*CloseUI: *PrintDensity

*% Print speed
*OpenUI *PrintSpeed: PickOne
*DefaultPrintSpeed: Medium
*PrintSpeed Slow/Slow: ""
*PrintSpeed Medium/Medium: ""
*PrintSpeed Fast/Fast: ""
*CloseUI: *PrintSpeed
```

## Установка драйвера

### Скрипт установки

```bash
#!/bin/bash

# Копирование драйвера
sudo cp -R MarklifePrinterDriver.dext /Library/DriverExtensions/

# Копирование PPD файлов
sudo cp PPD/*.ppd /Library/Printers/PPDs/Contents/Resources/

# Активация драйвера
sudo systemextensionsctl install /Library/DriverExtensions/MarklifePrinterDriver.dext

# Перезагрузка CUPS
sudo launchctl stop org.cups.cupsd
sudo launchctl start org.cups.cupsd

echo "Driver installed successfully!"
```

## Требования к подписи кода

1. **Apple Developer Account** (платный)
2. **DriverKit entitlements**
3. **Notarization** для распространения
4. **Provisioning profile**

## Тестирование

### Тестовые сценарии

1. Печать из TextEdit
2. Печать из Safari
3. Печать из Preview
4. Печать из сторонних приложений
5. Множественные копии
6. Различные размеры бумаги
7. Переподключение устройства
8. Обработка ошибок

### Инструменты отладки

```bash
# Просмотр логов драйвера
log stream --predicate 'subsystem == "com.marklife.driver"'

# Проверка статуса extension
systemextensionsctl list

# Тестирование CUPS
lpstat -p -d
lpoptions -p MarklifePrinter -l
```

## Альтернатива: CUPS фильтр

Если DriverKit слишком сложен, можно создать CUPS фильтр:

```
/usr/libexec/cups/filter/marklifefilter
```

Это проще, но менее интегрировано в систему.

## Ресурсы

- [DriverKit Documentation](https://developer.apple.com/documentation/driverkit)
- [CUPS Documentation](https://www.cups.org/doc/)
- [PPD Specification](https://www.cups.org/doc/spec-ppd.html)
- [System Extensions](https://developer.apple.com/documentation/systemextensions)

## Следующие шаги

1. Получить Apple Developer аккаунт
2. Создать базовый DriverKit extension
3. Протестировать с USB принтером
4. Добавить Bluetooth поддержку
5. Создать PPD файлы
6. Упаковать в installer
