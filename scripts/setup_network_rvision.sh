#!/bin/bash
#
# Скрипт для настройки статического IP, FQDN и /etc/hosts на Debian/РЕД ОС
# Использование: sudo ./setup_network.sh --interface ens192 --ip 10.10.45.10 --hostname master.rvisiontest.net
# Если аргументы не указаны, скрипт запросит их интерактивно.
#

set -e

# Значения по умолчанию
NETMASK="255.255.255.0"
GATEWAY="10.10.45.1"
DNS="10.10.45.1"
DOMAIN="rvisiontest.net"

# Обработка аргументов командной строки
while [[ $# -gt 0 ]]; do
    case "$1" in
        --interface|-i)
            INTERFACE="$2"
            shift 2
            ;;
        --ip|-a)
            IP="$2"
            shift 2
            ;;
        --hostname|-h)
            HOSTNAME="$2"
            shift 2
            ;;
        --netmask|-m)
            NETMASK="$2"
            shift 2
            ;;
        --gateway|-g)
            GATEWAY="$2"
            shift 2
            ;;
        --dns|-d)
            DNS="$2"
            shift 2
            ;;
        --domain|-D)
            DOMAIN="$2"
            shift 2
            ;;
        *)
            echo "Неизвестный аргумент: $1"
            exit 1
            ;;
    esac
done

# Если не заданы, запросить в интерактивном режиме
if [[ -z "$INTERFACE" ]]; then
    read -p "Введите имя сетевого интерфейса (например, ens192): " INTERFACE
fi
if [[ -z "$IP" ]]; then
    read -p "Введите IP-адрес (например, 10.10.45.10): " IP
fi
if [[ -z "$HOSTNAME" ]]; then
    read -p "Введите полное имя хоста (FQDN, например, master.rvisiontest.net): " HOSTNAME
fi

# Проверка прав root
if [[ $EUID -ne 0 ]]; then
    echo "Этот скрипт должен запускаться с правами root (sudo)." >&2
    exit 1
fi

echo "=== Настройка сетевого интерфейса $INTERFACE ==="

# 1. Создаём резервную копию текущего конфига
BACKUP="/etc/network/interfaces.bak.$(date +%Y%m%d%H%M%S)"
cp /etc/network/interfaces "$BACKUP"
echo "Создана резервная копия: $BACKUP"

# 2. Генерируем новый файл /etc/network/interfaces
# Сохраняем заголовок и loopback, добавляем наш интерфейс
cat > /etc/network/interfaces <<EOF
# This file describes the network interfaces available on your system
# and how to activate them. For more information, see interfaces(5).

source /etc/network/interfaces.d/*

# The loopback network interface
auto lo
iface lo inet loopback

# Основной сетевой интерфейс (статический IP)
auto $INTERFACE
iface $INTERFACE inet static
    address $IP
    netmask $NETMASK
    gateway $GATEWAY
    dns-nameservers $DNS
    dns-domain $DOMAIN
EOF

echo "Файл /etc/network/interfaces обновлён."

# 3. Настройка имени хоста (FQDN)
hostnamectl set-hostname "$HOSTNAME"
echo "Имя хоста установлено на: $HOSTNAME"

# 4. Обновляем /etc/hosts
# Удаляем старую запись с этим IP или FQDN, если она есть
sed -i "/^$IP\s/d" /etc/hosts
sed -i "/\s$HOSTNAME\s/d" /etc/hosts
# Добавляем новую запись в начало (после localhost)
SHORTNAME=$(echo "$HOSTNAME" | cut -d. -f1)
echo "$IP    $HOSTNAME    $SHORTNAME" >> /etc/hosts

echo "Запись в /etc/hosts добавлена: $IP $HOSTNAME $SHORTNAME"

# 5. Перезапускаем сеть
echo "Перезапуск сетевой службы..."
if systemctl restart networking 2>/dev/null; then
    echo "Сеть перезапущена (systemctl)."
elif service networking restart 2>/dev/null; then
    echo "Сеть перезапущена (service)."
else
    echo "Не удалось перезапустить сеть, попробуйте вручную: sudo ifdown $INTERFACE && sudo ifup $INTERFACE"
fi

# 6. Проверка
echo
echo "=== Проверка настроек ==="
ip addr show "$INTERFACE" | grep inet
echo "FQDN: $(hostname -f)"
echo "Пинг шлюза:"
ping -c 2 "$GATEWAY" || echo "Шлюз не отвечает, проверьте доступность."

echo
echo "Настройка завершена! Если всё OK, перезагрузите ВМ для полного применения."