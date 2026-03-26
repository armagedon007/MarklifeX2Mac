# Marklife macOS 🖨️

Нативное macOS приложение для создания и печати этикеток, портированное с Android версии Marklife V3.6.0.

![macOS](https://img.shields.io/badge/macOS-13.0+-blue)
![Swift](https://img.shields.io/badge/Swift-5.9+-orange)
![SwiftUI](https://img.shields.io/badge/SwiftUI-3.0+-green)
![License](https://img.shields.io/badge/license-TBD-lightgrey)

## 🎯 Возможности

- ✅ **Редактор этикеток** - Интуитивный редактор с поддержкой текста, изображений, QR-кодов и штрих-кодов
- ✅ **Bluetooth печать** - Беспроводное подключение к термопринтерам через BLE
- ✅ **Шаблоны** - Библиотека готовых шаблонов для быстрого старта
- ✅ **Современный UI** - Нативный SwiftUI интерфейс с поддержкой темной темы
- 🚧 **Драйвер печати** - Интеграция в системный диалог печати (в разработке)

## 📋 Требования

- macOS 13.0 или новее
- Xcode 15.0 или новее
- Swift 5.9 или новее
- Bluetooth-совместимый термопринтер (опционально)

## 🚀 Быстрый старт

### 1. Клонирование проекта

```bash
git clone https://github.com/yourusername/marklife-macos.git
cd marklife-macos/MarklifeMac
```

### 2. Открытие в Xcode

```bash
open MarklifeMac.xcodeproj
```

### 3. Настройка разрешений

Добавьте в `Info.plist`:

```xml
<key>NSBluetoothAlwaysUsageDescription</key>
<string>Marklife needs Bluetooth to connect to label printers</string>
```

### 4. Запуск

Нажмите `⌘R` или выберите `Product → Run`

## 📚 Документация

- 📖 [Начало работы](GETTING_STARTED.md) - Пошаговое руководство
- 🏗️ [Структура проекта](PROJECT_STRUCTURE.md) - Архитектура и компоненты
- 🔄 [Руководство по миграции](MIGRATION_GUIDE.md) - Портирование с Android
- 🚗 [План драйвера](Driver/DRIVER_PLAN.md) - Разработка DriverKit драйвера
- 📊 [Статистика проекта](PROJECT_STATS.md) - Метрики и оценки
- 📝 [Итоговый обзор](SUMMARY.md) - Полный обзор проекта

## 🏗️ Архитектура

```
┌─────────────────────────────────────────┐
│           SwiftUI Views                 │
│  (Home, Editor, Templates, Devices)     │
└──────────────┬──────────────────────────┘
               │
┌──────────────▼──────────────────────────┐
│          AppState                       │
│     (ObservableObject)                  │
└──────────────┬──────────────────────────┘
               │
┌──────────────▼──────────────────────────┐
│         Services                        │
│  - BluetoothManager                     │
│  - PrintEngine                          │
└──────────────┬──────────────────────────┘
               │
┌──────────────▼──────────────────────────┐
│         Models                          │
│  - Label, Sticker                       │
│  - PrinterDevice                        │
└─────────────────────────────────────────┘
```

## 📦 Структура проекта

```
MarklifeMac/
├── MarklifeMac/              # Основное приложение
│   ├── Core/                 # Глобальное состояние
│   ├── Models/               # Модели данных
│   ├── Bluetooth/            # BLE менеджер
│   ├── Print/                # Движок печати
│   └── Views/                # UI компоненты
├── Driver/                   # Драйвер печати (планируется)
└── Docs/                     # Документация
```

## 🛠️ Технологии

- **Swift 5.9+** - Язык программирования
- **SwiftUI** - Декларативный UI фреймворк
- **Combine** - Реактивное программирование
- **CoreBluetooth** - Bluetooth Low Energy
- **CoreGraphics** - Рендеринг графики
- **DriverKit** - Драйвер печати (планируется)

## 🔧 Сборка

### Из Xcode

```bash
# Debug
⌘B

# Release
Product → Archive
```

### Из командной строки

```bash
# Debug
xcodebuild -project MarklifeMac.xcodeproj \
           -scheme MarklifeMac \
           -configuration Debug \
           build

# Release
xcodebuild -project MarklifeMac.xcodeproj \
           -scheme MarklifeMac \
           -configuration Release \
           build
```

## 🧪 Тестирование

```bash
# Unit тесты
xcodebuild test -project MarklifeMac.xcodeproj \
                -scheme MarklifeMac \
                -destination 'platform=macOS'

# UI тесты
xcodebuild test -project MarklifeMac.xcodeproj \
                -scheme MarklifeMac \
                -destination 'platform=macOS' \
                -only-testing:MarklifeMacUITests
```

## 📱 Поддерживаемые принтеры

- Marklife D110
- Marklife B21
- Marklife M110
- Другие TSPL-совместимые термопринтеры

## 🗺️ Roadmap

### v1.0.0 - MVP (Q2 2024)
- [x] Базовая архитектура
- [x] Bluetooth менеджер
- [x] Простой редактор
- [ ] Базовая печать

### v1.1.0 - Полный функционал (Q3 2024)
- [ ] Продвинутый редактор
- [ ] QR/Barcode генерация
- [ ] Импорт изображений
- [ ] Шаблоны

### v1.2.0 - Драйвер (Q4 2024)
- [ ] DriverKit extension
- [ ] PPD файлы
- [ ] Системная интеграция

### v2.0.0 - AI функции (Q1 2025)
- [ ] OCR
- [ ] AI генерация дизайна
- [ ] Облачная синхронизация

## 🤝 Вклад в проект

Мы приветствуем вклад в проект! Пожалуйста:

1. Fork проекта
2. Создайте feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit изменения (`git commit -m 'Add some AmazingFeature'`)
4. Push в branch (`git push origin feature/AmazingFeature`)
5. Откройте Pull Request

## 📄 Лицензия

Определяется владельцем оригинального Android приложения.

## 👥 Авторы

Портировано с Android версии Marklife V3.6.0

## 📞 Поддержка

- 📧 Email: support@marklife.com
- 🐛 Issues: [GitHub Issues](https://github.com/yourusername/marklife-macos/issues)
- 📖 Документация: [Wiki](https://github.com/yourusername/marklife-macos/wiki)

## 🙏 Благодарности

- Команде разработчиков оригинального Android приложения
- Сообществу Swift и SwiftUI
- Всем контрибьюторам

---

**Сделано с ❤️ для macOS**
