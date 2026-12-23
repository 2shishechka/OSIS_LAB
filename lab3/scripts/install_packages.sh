#!/bin/bash
# Скрипт установки пакетов, необходимых для лабораторной работы №3.
# Устанавливает: vim, curl, net-tools, apache2.
# Запуск: sudo ./install_packages.sh

PACKAGES="vim curl net-tools apache2"

if [ "$(id -u)" -ne 0 ]; then
    echo "Ошибка: скрипт нужно запускать с правами root — sudo $0"
    exit 1
fi

echo "=== Обновление списка пакетов ==="
apt-get update

echo "=== Установка пакетов: $PACKAGES ==="
apt-get install -y $PACKAGES

echo "=== Проверка установленных пакетов ==="
dpkg -l $PACKAGES | grep '^ii'
