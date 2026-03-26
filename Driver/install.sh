#!/bin/bash

# Скрипт установки драйвера Marklife для macOS
# Требует прав администратора

set -e

echo "=== Установка драйвера Marklife X2 ==="
echo ""

# Проверка прав
if [ "$EUID" -ne 0 ]; then 
    echo "❌ Требуются права администратора"
    echo "Запустите: sudo ./install.sh"
    exit 1
fi

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"

echo "📁 Директория установки: $SCRIPT_DIR"
echo ""

# 1. Компиляция Swift фильтра
echo "🔨 Компиляция CUPS фильтра..."
cd "$SCRIPT_DIR/cups-filter"

swiftc -O \
    -o marklife-filter \
    marklife-filter.swift \
    -lz

if [ ! -f "marklife-filter" ]; then
    echo "❌ Ошибка компиляции фильтра"
    exit 1
fi

echo "✅ Фильтр скомпилирован"
echo ""

# 2. Установка фильтра
echo "📦 Установка CUPS фильтра..."
FILTER_DIR="/usr/libexec/cups/filter"

if [ ! -d "$FILTER_DIR" ]; then
    echo "❌ Директория CUPS фильтров не найдена: $FILTER_DIR"
    exit 1
fi

cp marklife-filter "$FILTER_DIR/"
chmod 755 "$FILTER_DIR/marklife-filter"
chown root:wheel "$FILTER_DIR/marklife-filter"

echo "✅ Фильтр установлен: $FILTER_DIR/marklife-filter"
echo ""

# 3. Установка PPD файла
echo "📄 Установка PPD файла..."
PPD_DIR="/Library/Printers/PPDs/Contents/Resources"
CUPS_PPD_DIR="/etc/cups/ppd"

# Установка в /Library/Printers
if [ ! -d "$PPD_DIR" ]; then
    echo "⚠️  Создание директории PPD: $PPD_DIR"
    mkdir -p "$PPD_DIR"
fi

cp "$SCRIPT_DIR/ppd/Marklife-X2.ppd" "$PPD_DIR/"
chmod 644 "$PPD_DIR/Marklife-X2.ppd"
chown root:wheel "$PPD_DIR/Marklife-X2.ppd"

echo "✅ PPD установлен: $PPD_DIR/Marklife-X2.ppd"

# Установка в /etc/cups/ppd для активного использования CUPS
if [ ! -d "$CUPS_PPD_DIR" ]; then
    echo "⚠️  Создание директории CUPS PPD: $CUPS_PPD_DIR"
    mkdir -p "$CUPS_PPD_DIR"
fi

cp "$SCRIPT_DIR/ppd/Marklife-X2.ppd" "$CUPS_PPD_DIR/"
chmod 644 "$CUPS_PPD_DIR/Marklife-X2.ppd"
chown root:wheel "$CUPS_PPD_DIR/Marklife-X2.ppd"

echo "✅ PPD скопирован в CUPS: $CUPS_PPD_DIR/Marklife-X2.ppd"
echo ""

# 4. Перезапуск CUPS
echo "🔄 Перезапуск CUPS..."
launchctl stop org.cups.cupsd 2>/dev/null || true
sleep 1
launchctl start org.cups.cupsd

echo "✅ CUPS перезапущен"
echo ""

# 5. Установка Bluetooth backend
echo "📡 Установка Bluetooth backend..."
BACKEND_DIR="/usr/libexec/cups/backend"

cd "$SCRIPT_DIR/cups-backend"

cp marklife-ble.sh "$BACKEND_DIR/marklife-ble"
chmod 755 "$BACKEND_DIR/marklife-ble"
chown root:wheel "$BACKEND_DIR/marklife-ble"

echo "✅ Bluetooth backend установлен: $BACKEND_DIR/marklife-ble"
echo ""

# 6. Инструкции по добавлению принтера
echo "=== ✅ Установка завершена ==="
echo ""

# 6. Автоматическое добавление принтера
echo "🖨️  Добавление принтера в систему..."

# Проверяем, существует ли уже принтер
if lpstat -p MarklifeX2 >/dev/null 2>&1; then
    echo "⚠️  Принтер MarklifeX2 уже существует, удаляем старый..."
    lpadmin -x MarklifeX2
fi

# Добавляем принтер
lpadmin -p MarklifeX2 \
    -E \
    -v marklife-ble://auto \
    -P /Library/Printers/PPDs/Contents/Resources/Marklife-X2.ppd \
    -D "Marklife X2 Label Printer" \
    -L "Bluetooth"

if [ $? -eq 0 ]; then
    echo "✅ Принтер MarklifeX2 добавлен в систему"
    
    # Устанавливаем как принтер по умолчанию (опционально)
    # lpadmin -d MarklifeX2
    
    # Включаем принтер
    cupsenable MarklifeX2
    cupsaccept MarklifeX2
    
    echo "✅ Принтер активирован и готов к работе"
else
    echo "❌ Ошибка добавления принтера"
fi

echo ""
echo "📝 Информация о принтере:"
lpstat -p MarklifeX2 -l
echo ""
echo "📋 Доступные параметры:"
lpoptions -p MarklifeX2 -l
echo ""
echo "📝 Следующие шаги:"
echo ""
echo "1. Принтер MarklifeX2 уже добавлен в систему"
echo "2. Запустите приложение MarklifeMac.app"
echo "3. Приложение должно быть запущено для обработки заданий печати"
echo "4. Откройте любое приложение и выберите Файл → Печать"
echo "5. Выберите принтер MarklifeX2"
echo ""
echo "Проверка статуса принтера:"
echo "  lpstat -p MarklifeX2"
echo "  lpoptions -p MarklifeX2 -l"
echo ""
echo "Тестовая печать:"
echo "  echo 'Test' | lp -d MarklifeX2"
echo "  lp -d MarklifeX2 -o PageSize=40x30mm test.pdf"
echo ""
echo "Удаление принтера:"
echo "  sudo lpadmin -x MarklifeX2"
echo ""
echo "Логи:"
echo "  /tmp/marklife-filter.log - фильтр печати"
echo "  /tmp/marklife-ble-backend.log - Bluetooth backend"
echo "  /var/log/cups/error_log - CUPS"
echo ""

echo ""
echo "========================================="
echo "📦 Установка демона MarklifePrintService"
echo "========================================="
echo ""

# Проверяем наличие проекта демона
if [ ! -d "../MarklifePrintService" ]; then
    echo "⚠️  Проект MarklifePrintService не найден"
    echo "Пропускаем установку демона..."
else
    # Собираем демон
    echo "🔨 Компиляция MarklifePrintService..."
    
    # Создаём временную директорию для сборки
    BUILD_DIR="/tmp/marklife-service-build"
    rm -rf "$BUILD_DIR"
    
    # Копируем исходники демона
    mkdir -p "$BUILD_DIR"
    cp -R ../MarklifePrintService "$BUILD_DIR/"
    cp -R ../MarklifeMac/Bluetooth "$BUILD_DIR/MarklifePrintService/"
    cp -R ../MarklifeMac/Core "$BUILD_DIR/MarklifePrintService/"
    cp -R ../MarklifeMac/Models "$BUILD_DIR/MarklifePrintService/"
    cp -R ../MarklifeMac/Print "$BUILD_DIR/MarklifePrintService/"
    
    echo "✅ Исходники подготовлены"
    
    # Копируем в /Applications
    echo "📦 Копирование в /Applications..."
    sudo rm -rf /Applications/MarklifePrintService.app
    
    # Создаём структуру приложения вручную
    sudo mkdir -p /Applications/MarklifePrintService.app/Contents/MacOS
    sudo mkdir -p /Applications/MarklifePrintService.app/Contents/Resources
    
    # Копируем Info.plist
    sudo cp "$BUILD_DIR/MarklifePrintService/Info.plist" /Applications/MarklifePrintService.app/Contents/
    
    echo "⚠️  Для полной установки демона необходимо:"
    echo "   1. Открыть проект MarklifePrintService в Xcode"
    echo "   2. Собрать проект (Cmd+B)"
    echo "   3. Скопировать .app в /Applications"
    echo ""
    
    # Создаём LaunchAgent для автозапуска
    echo "⚙️  Настройка автозапуска..."
    mkdir -p ~/Library/LaunchAgents
    
    cat > ~/Library/LaunchAgents/com.marklife.printservice.plist << 'PLIST_EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>com.marklife.printservice</string>
    <key>ProgramArguments</key>
    <array>
        <string>/Applications/MarklifePrintService.app/Contents/MacOS/MarklifePrintService</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <true/>
    <key>StandardOutPath</key>
    <string>/tmp/marklife-service.log</string>
    <key>StandardErrorPath</key>
    <string>/tmp/marklife-service-error.log</string>
</dict>
</plist>
PLIST_EOF
    
    echo "✅ LaunchAgent создан: ~/Library/LaunchAgents/com.marklife.printservice.plist"
    
    # Пытаемся загрузить LaunchAgent (если демон уже собран)
    if [ -f "/Applications/MarklifePrintService.app/Contents/MacOS/MarklifePrintService" ]; then
        echo "🚀 Запуск демона..."
        launchctl unload ~/Library/LaunchAgents/com.marklife.printservice.plist 2>/dev/null
        launchctl load ~/Library/LaunchAgents/com.marklife.printservice.plist
        echo "✅ Демон запущен"
    else
        echo "⚠️  Демон не собран, автозапуск будет работать после сборки"
    fi
fi

echo ""
echo "========================================="
echo "✅ Установка завершена!"
echo "========================================="
echo ""
echo "📋 Установленные компоненты:"
echo "  • CUPS filter: /usr/libexec/cups/filter/marklife-filter"
echo "  • CUPS backend: /usr/libexec/cups/backend/marklife-ble"
echo "  • PPD файл: /Library/Printers/PPDs/Contents/Resources/Marklife-X2.ppd"
echo "  • Принтер: MarklifeX2"
echo "  • LaunchAgent: ~/Library/LaunchAgents/com.marklife.printservice.plist"
echo ""
echo "🎯 Следующие шаги:"
echo "  1. Соберите MarklifePrintService в Xcode"
echo "  2. Скопируйте в /Applications"
echo "  3. Запустите: launchctl load ~/Library/LaunchAgents/com.marklife.printservice.plist"
echo "  4. Иконка появится в menu bar"
echo "  5. Подключитесь к принтеру через меню"
echo "  6. Печатайте из любого приложения!"
echo ""
echo "📊 Проверка:"
echo "  lpstat -p MarklifeX2"
echo "  tail -f /tmp/marklife-ble-backend.log"
echo "  tail -f /tmp/marklife-service.log"
echo ""
