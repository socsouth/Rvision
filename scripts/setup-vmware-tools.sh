#!/bin/bash
# Скрипт для настройки репозиториев Debian и установки open-vm-tools

set -e

# Проверка прав root
if [[ $EUID -ne 0 ]]; then
   echo "Этот скрипт должен запускаться от root (используйте sudo)"
   exit 1
fi

SOURCES="/etc/apt/sources.list"
BACKUP="${SOURCES}.bak"

# Резервное копирование
if [[ ! -f "$BACKUP" ]]; then
    cp "$SOURCES" "$BACKUP"
    echo "Создана резервная копия $BACKUP"
fi

# Функция проверки наличия строки с сетевым репозиторием
contains_deb_line() {
    grep -q "^deb http://deb.debian.org/debian bookworm" "$SOURCES"
}

# Функция добавления репозиториев, если их нет
add_repos() {
    if contains_deb_line; then
        echo "Сетевые репозитории Debian 12 уже присутствуют в $SOURCES"
    else
        echo "Добавляем сетевые репозитории Debian 12 (bookworm)..."
        # Комментируем все cdrom строки
        sed -i 's/^deb cdrom:/#deb cdrom:/' "$SOURCES"
        # Добавляем репозитории
        cat >> "$SOURCES" <<EOF

# Debian 12 (bookworm) network repositories
deb http://deb.debian.org/debian bookworm main contrib non-free non-free-firmware
deb http://deb.debian.org/debian-security bookworm-security main contrib non-free non-free-firmware
deb http://deb.debian.org/debian bookworm-updates main contrib non-free non-free-firmware
EOF
        echo "Репозитории добавлены."
    fi
}

# Обновление списка пакетов
update_apt() {
    echo "Обновление списка пакетов (apt update)..."
    apt update
}

# Меню выбора пакета
show_menu() {
    echo "Выберите вариант установки VMware Tools:"
    echo "1) open-vm-tools (для серверных систем без графики)"
    echo "2) open-vm-tools-desktop (для рабочих станций с графическим интерфейсом)"
    echo "3) Выход без установки"
    read -p "Введите номер [1-3]: " choice
    case $choice in
        1)
            echo "Устанавливаем open-vm-tools..."
            apt install -y open-vm-tools
            ;;
        2)
            echo "Устанавливаем open-vm-tools-desktop..."
            apt install -y open-vm-tools-desktop
            ;;
        3)
            echo "Выход."
            exit 0
            ;;
        *)
            echo "Неверный ввод, попробуйте снова."
            show_menu
            ;;
    esac
}

# Основной процесс
add_repos
update_apt
show_menu

# Предложение перезагрузки
read -p "Установка завершена. Перезагрузить виртуальную машину сейчас? (y/n): " reboot_ans
if [[ "$reboot_ans" =~ ^[Yy]$ ]]; then
    echo "Перезагрузка..."
    reboot
else
    echo "Перезагрузку можно выполнить позже командой 'sudo reboot'."
fi