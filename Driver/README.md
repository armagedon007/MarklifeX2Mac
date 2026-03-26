# Драйвер Marklife X2 для macOS

Системный драйвер печати для принтеров этикеток Marklife X2, интегрируется с CUPS и позволяет печатать из любых приложений macOS.

## Возможности

- ✅ Печать из любых приложений (Safari, Preview, TextEdit, Word, и т.д.)
- ✅ Системный диалог печати macOS
- ✅ Поддержка различных размеров этикеток
- ✅ Настройка плотности печати
- ✅ Множественные копии
- ✅ USB и Bluetooth подключение

## Требования

- macOS 10.15 (Catalina) или новее
- Права администратора для установки
- Swift 5.0+ (входит в Xcode Command Line Tools)

## Установка

### 1. Установка Xcode Command Line Tools (если не установлены)

```bash
xcode-select --install
```

### 2. Установка драйвера

```bash
cd MarklifeMac/Driver
sudo ./install.sh
```

Скрипт установки:
- Скомпилирует CUPS фильтр из Swift кода
- Установит фильтр в `/usr/libexec/cups/filter/`
- Установит PPD файл в `/Library/Printers/PPDs/`
- Создаст Bluetooth backend
- Перезапустит CUPS

### 3. Добавление принтера

#### Через GUI:

1. Откройте **Системные настройки** → **Принтеры и сканеры**
2. Нажмите **+** для добавления принтера
3. Выберите ваш принтер Marklife X2 из списка
4. В поле **Использовать** выберите: **Marklife X2**
5. Нажмите **Добавить**

#### Через командную строку:

```bash
# USB принтер
sudo lpadmin -p MarklifeX2 -E -v usb://Marklife/X2 \
    -P /Library/Printers/PPDs/Contents/Resources/Marklife-X2.ppd

# Bluetooth принтер (замените MAC адрес)
sudo lpadmin -p MarklifeX2 -E -v marklife-bluetooth://06:13:BB:E6:C7:60 \
    -P /Library/Printers/PPDs/Contents/Resources/Marklife-X2.ppd

# Установить как принтер по умолчанию
sudo lpadmin -d MarklifeX2
```

## Использование

### Печать из приложений

1. Откройте документ/изображение в любом приложении
2. Выберите **Файл** → **Печать** (⌘P)
3. Выберите принтер **Marklife X2**
4. Настройте параметры:
   - **Размер бумаги**: 40x30mm, 50x30mm, 60x40mm, и т.д.
   - **Плотность**: Light, Medium, Dark
   - **Копии**: 1-5
5. Нажмите **Печать**

### Печать из командной строки

```bash
# Печать текстового файла
lp -d MarklifeX2 document.txt

# Печать PDF
lp -d MarklifeX2 label.pdf

# Печать изображения
lp -d MarklifeX2 image.png

# С параметрами
lp -d MarklifeX2 -o PageSize=50x30mm -o PrintDensity=Dark -n 3 label.pdf
```

### Проверка статуса

```bash
# Список принтеров
lpstat -p -d

# Параметры принтера
lpoptions -p MarklifeX2 -l

# Очередь печати
lpq -P MarklifeX2

# Отмена задания
cancel MarklifeX2-123
```

## Поддерживаемые размеры этикеток

- 40x30 mm (по умолчанию)
- 50x30 mm
- 60x40 mm
- 80x60 mm
- 100x80 mm

## Настройки печати

### Плотность (Print Density)

- **Light** (1) - для тонкой бумаги
- **Medium** (2) - стандартная (по умолчанию)
- **Dark** (3) - для плотной бумаги или лучшей контрастности

### Тип носителя (Media Type)

- **Label Paper** - этикеточная бумага с промежутками (по умолчанию)
- **Continuous Paper** - непрерывная бумага

## Отладка

### Логи фильтра

```bash
# Просмотр логов в реальном времени
tail -f /tmp/marklife-filter.log

# Просмотр всех логов
cat /tmp/marklife-filter.log
```

### Логи CUPS

```bash
# Системные логи CUPS
tail -f /var/log/cups/error_log

# Логи конкретного задания
tail -f /var/log/cups/page_log
```

### Тестирование фильтра вручную

```bash
# Тест с PDF файлом
/usr/libexec/cups/filter/marklife-filter \
    1 user "Test Job" 1 "PageSize=40x30mm PrintDensity=2" \
    test.pdf > output.bin

# Проверка размера выходных данных
ls -lh output.bin
```

### Проверка PPD

```bash
# Валидация PPD файла
cupstestppd /Library/Printers/PPDs/Contents/Resources/Marklife-X2.ppd

# Просмотр параметров PPD
lpoptions -p MarklifeX2 -l
```

## Удаление драйвера

```bash
# Удалить принтер
sudo lpadmin -x MarklifeX2

# Удалить файлы драйвера
sudo rm /usr/libexec/cups/filter/marklife-filter
sudo rm /usr/libexec/cups/backend/marklife-bluetooth
sudo rm /Library/Printers/PPDs/Contents/Resources/Marklife-X2.ppd

# Перезапустить CUPS
sudo launchctl stop org.cups.cupsd
sudo launchctl start org.cups.cupsd
```

## Структура драйвера

```
Driver/
├── cups-filter/
│   └── marklife-filter.swift      # CUPS фильтр (Swift)
├── ppd/
│   └── Marklife-X2.ppd            # Описание принтера
├── install.sh                      # Скрипт установки
└── README.md                       # Документация
```

## Как это работает

1. **Приложение** отправляет задание печати в CUPS
2. **CUPS** конвертирует документ в PDF
3. **marklife-filter** (наш фильтр):
   - Читает PDF
   - Конвертирует в изображение (203 DPI)
   - Масштабирует под размер этикетки
   - Преобразует в монохромный bitmap
   - Сжимает данные (zlib, windowBits=10)
   - Генерирует команды X2 BLE протокола
   - Отправляет на stdout
4. **CUPS backend** отправляет данные на принтер (USB/Bluetooth)

## Протокол X2 BLE

Драйвер использует протокол X2 BLE (protocol 8):

1. Set Density (`0x1F 0x70 0x02 <density>`)
2. Wakeup (12 zero bytes)
3. Enable Printer (`0x1F 0xC0 0x01 0x00`)
4. Adjust Position (`0x1F 0x11 0x51 0x00 0x00`)
5. Bitmap Data (`0x1F 0x10 ...`) - сжатые данные
6. Printer Location (`0x1F 0x12 0x20 0x00`)
7. Stop Command (`0x1F 0xC0 0x01 0x01`)
8. Adjust Position (`0x1F 0x11 0x50 0x00 0x00`)

## Известные проблемы

- Bluetooth backend требует предварительного сопряжения устройства
- Для USB может потребоваться установка драйвера USB-Serial
- Некоторые приложения могут не поддерживать нестандартные размеры бумаги

## Поддержка

Логи фильтра: `/tmp/marklife-filter.log`
Логи CUPS: `/var/log/cups/error_log`

## Лицензия

Proprietary
