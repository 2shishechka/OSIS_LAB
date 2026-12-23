# Лабораторная работа №3. Управление пакетами, службами и сетевой диагностикой в Debian

## Цель работы

Научиться настраивать репозитории APT и устанавливать пакеты, создавать скрипты автоматической установки, управлять системными службами через `systemctl`, настраивать автозапуск и расписание задач через `cron`, конфигурировать статический IP-адрес через `/etc/network/interfaces`, а также диагностировать сетевые проблемы командами `traceroute`, `netstat`, `ss`.

## Задание

1. **Управление пакетами:**
   - Настроить файл `/etc/apt/sources.list` для использования официальных и зеркальных репозиториев Debian.
   - Установить пакеты: `vim`, `curl`, `net-tools`, `apache2`.
   - Создать bash-скрипт, который устанавливает все перечисленные выше пакеты.
2. **Работа с системными службами:**
   - Настроить автозапуск Apache и SSH при старте системы.
   - Использовать команды `systemctl` для включения, отключения и проверки статуса сервисов.
   - Настроить ежедневный перезапуск Apache с использованием `cron`.
3. **Конфигурация сети:**
   - Настроить статический IP-адрес для виртуальной машины.
   - Изучить файл `/etc/network/interfaces` и настроить параметры сети.
   - Проверить сетевую конфигурацию с использованием команд `ifconfig`, `ip`, `ping`.
4. **Диагностика сетевых проблем:**
   - Использовать команды `traceroute`, `netstat`, `ss` для диагностики сетевых проблем.
   - Объяснить смысл команд и примеры использования.

## Используемое окружение

| Компонент | Значение |
|---|---|
| Основная система (хост) | Windows 11, Oracle VirtualBox 7.2.20 |
| Виртуальная машина | `2zayka` (Debian GNU/Linux 13 trixie, 64-bit, ядро 6.12.111+deb13-amd64) |
| Пользователь, выполняющий команды | `zayka` (член группы `sudo`) |
| Вход в ВМ | SSH с хоста с ключом `lab1_key` из лабораторной №1: `ssh -i ~/.ssh/lab1_key -p 2222 zayka@127.0.0.1` (NAT-проброс) или `ssh -i ~/.ssh/lab1_key zayka@172.27.22.200` (статический bridged-адрес) |
| Графическое окружение ВМ | GNOME; все команды в отчёте выполнены в видимом терминале ВМ |

> Команды с `sudo` требуют пароль пользователя `zayka`; он в отчёт не записывается. Пароли в отчёте не приводятся.

### Особенность сети в этой лабораторной

В лабораторной №1 основной компьютер был в сети `192.168.1.0/24`, и bridged-интерфейс ВМ `enp0s3` получал адрес `192.168.1.111` по DHCP. Перед выполнением лабораторной №3 хост оказался подключён к другой сети — `172.27.22.0/24` (раздача Wi-Fi), поэтому `enp0s3` при загрузке получил по DHCP новый адрес `172.27.22.26/24`, шлюз `172.27.22.1`. NAT-интерфейс `enp0s8` (второй адаптер VirtualBox с пробросом порта SSH `127.0.0.1:2222 → 22`) продолжил работать без изменений: адрес `10.0.3.15/24`, шлюз `10.0.3.2`. Статический адрес в разделе 3 настроен в текущей сети `172.27.22.0/24`.

## Оглавление

- [0. Исходное состояние системы](#0-исходное-состояние-системы)
- [1. Управление пакетами](#1-управление-пакетами)
  - [1.1. Настройка /etc/apt/sources.list](#11-настройка-etcaptsourceslist)
  - [1.2. Установка пакетов vim, curl, net-tools, apache2](#12-установка-пакетов-vim-curl-net-tools-apache2)
  - [1.3. Bash-скрипт автоматической установки пакетов](#13-bash-скрипт-автоматической-установки-пакетов)
- [2. Работа с системными службами](#2-работа-с-системными-службами)
  - [2.1. Автозапуск Apache и SSH при старте системы](#21-автозапуск-apache-и-ssh-при-старте-системы)
  - [2.2. Управление службами командами systemctl](#22-управление-службами-командами-systemctl)
  - [2.3. Ежедневный перезапуск Apache через cron](#23-ежедневный-перезапуск-apache-через-cron)
- [3. Конфигурация сети](#3-конфигурация-сети)
  - [3.1. Исходная конфигурация и подготовка NetworkManager](#31-исходная-конфигурация-и-подготовка-networkmanager)
  - [3.2. Настройка статического IP в /etc/network/interfaces](#32-настройка-статического-ip-в-etcnetworkinterfaces)
  - [3.3. Проверка сетевой конфигурации: ifconfig, ip, ping](#33-проверка-сетевой-конфигурации-ifconfig-ip-ping)
- [4. Диагностика сетевых проблем](#4-диагностика-сетевых-проблем)
  - [4.1. traceroute](#41-traceroute)
  - [4.2. netstat](#42-netstat)
  - [4.3. ss](#43-ss)
  - [4.4. Сравнение и примеры использования](#44-сравнение-и-примеры-использования)
- [5. Проверка после перезагрузки и итоги](#5-проверка-после-перезагрузки-и-итоги)
- [Список скриншотов](#список-скриншотов)
- [Приложенные файлы](#приложенные-файлы)

---

## 0. Исходное состояние системы

**Что делаем.** Перед началом работы фиксируем исходное состояние сети и пакетов.

```bash
ip -br addr
ip route
```

До настройки: `enp0s3` (bridged) имеет адрес `172.27.22.26/24`, полученный по DHCP, `enp0s8` (NAT) — `10.0.3.15/24`. Маршрут по умолчанию — через NAT-шлюз `10.0.3.2` (метрика 100), второй маршрут — через `172.27.22.1` (метрика 300). Сетью управляет NetworkManager: активны профили `NAT` (enp0s8) и `Bridged` (enp0s3).

![Сетевое состояние до изменений](screenshots/01-network-before.png)

Проверяем, что из требуемых пакетов уже установлено:

```bash
dpkg -l vim curl net-tools apache2 2>&1 | tail -n +6
```

До работы: `curl` уже установлен (8.14.1-2+deb13u7), а `vim`, `net-tools`, `apache2` отсутствуют; `apache2` не активен (`inactive`, `not-found`). Служба `cron` активна и включена, `ifupdown` (команды `ifup`/`ifdown`) и NetworkManager установлены.

---

## 1. Управление пакетами

### 1.1. Настройка /etc/apt/sources.list

**Задание:** настроить файл `/etc/apt/sources.list` для использования официальных и зеркальных репозиториев Debian.

**Теория.** Файл `/etc/apt/sources.list` содержит список репозиториев, из которых APT берёт пакеты. Формат строки: `deb <URL> <дистрибутив> <компоненты>`. В Debian 13 (trixie) используются компоненты `main`, `contrib`, `non-free`, `non-free-firmware`. Официальные серверы — `deb.debian.org` (основной) и `security.debian.org` (обновления безопасности). Для ускорения загрузки в России можно добавить зеркало, например `mirror.yandex.ru`.

**Что делаем.** Смотрим исходный файл:

```bash
cat /etc/apt/sources.list
```

Исходный файл содержал только официальные репозитории Debian (`deb.debian.org` — trixie, trixie-updates; `security.debian.org` — trixie-security), компоненты `main non-free-firmware`, а также строки `deb-src`.

![Исходный /etc/apt/sources.list](screenshots/02-apt-sources-before.png)

Делаем резервную копию и записываем новый файл:

```bash
sudo cp /etc/apt/sources.list /etc/apt/sources.list.bak
sudo tee /etc/apt/sources.list > /dev/null <<'EOF'
# Официальные репозитории Debian
deb http://deb.debian.org/debian trixie main contrib non-free non-free-firmware
deb http://deb.debian.org/debian trixie-updates main contrib non-free non-free-firmware
deb http://security.debian.org/debian-security trixie-security main contrib non-free non-free-firmware

# Зеркало Debian (Яндекс)
deb http://mirror.yandex.ru/debian trixie main contrib non-free non-free-firmware
deb http://mirror.yandex.ru/debian trixie-updates main contrib non-free non-free-firmware
deb http://mirror.yandex.ru/debian-security trixie-security main contrib non-free non-free-firmware
EOF
```

Проверяем:

```bash
cat /etc/apt/sources.list
```

В новом файле — три строки официальных репозиториев Debian (основной, обновления, безопасность) и три строки зеркала Яндекса (`mirror.yandex.ru/debian`, `mirror.yandex.ru/debian-security`), добавлены компоненты `contrib` и `non-free`. Строки `deb-src` (исходные коды) убраны, чтобы не скачивать лишние индексы.

![Настроенный /etc/apt/sources.list — официальные репозитории и зеркало Яндекса](screenshots/03-apt-sources-configured.png)

Обновляем списки пакетов:

```bash
sudo apt-get update
```

APT обращается и к официальным серверам (`deb.debian.org`, `security.debian.org`), и к зеркалу (`mirror.yandex.ru`): в выводе строки `Пол:… http://mirror.yandex.ru/debian …` и `http://deb.debian.org/…`. В конце: `Получено 34,6 MB за 50с (691 kB/s)`, `Чтение списков пакетов… Готово`. Ошибок нет — оба источника доступны.

![Обновление списков пакетов: загружены индексы официальных репозиториев и зеркала](screenshots/04-apt-update.png)

> Примечание: если в файле одновременно указаны официальные репозитории и зеркало, APT скачивает индексы из обоих источников (это занимает больше времени, но не является ошибкой). Для реальной работы обычно оставляют что-то одно: либо только официальные серверы, либо официальные + зеркало для разных компонентов. В учебной работе показаны оба варианта.

### 1.2. Установка пакетов vim, curl, net-tools, apache2

**Задание:** установить пакеты `vim`, `curl`, `net-tools`, `apache2`.

**Что делаем.** Устанавливаем пакеты одной командой:

```bash
sudo apt-get install -y vim curl net-tools apache2
```

APT сообщает: `Уже установлен пакет curl самой новой версии (8.14.1-2+deb13u7)`, будут установлены 6 новых пакетов: `apache2`, `apache2-data`, `apache2-utils`, `net-tools`, `vim`, `vim-runtime` (необходимо скачать 9 676 kB). Ключ `-y` — автоматическое подтверждение установки.

В конце установки APT включает модули Apache и создаёт ссылки автозапуска:

```text
Enabling site 000-default.
Created symlink '/etc/systemd/system/multi-user.target.wants/apache2.service' → '/usr/lib/systemd/system/apache2.service'.
Created symlink '/etc/systemd/system/multi-user.target.wants/apache-htcacheclean.service' → '/usr/lib/systemd/system/apache-htcacheclean.service'.
```

![Установка пакетов: завершение настройки Apache](screenshots/05-packages-install-progress.png)

Проверяем установленные версии:

```bash
dpkg -l vim curl net-tools apache2 | grep ^ii | awk '{print $2, $3}'
vim --version | head -1
/usr/sbin/ifconfig --version
/usr/sbin/apache2 -v
```

Результат:

| Пакет | Версия | Назначение |
|---|---|---|
| `vim` | 2:9.1.1230-2+deb13u2 | текстовый редактор Vi IMproved 9.1 |
| `curl` | 8.14.1-2+deb13u7 | утилита передачи данных по URL (уже была установлена) |
| `net-tools` | 2.10-1.3 | сетевые утилиты: `ifconfig`, `netstat`, `route` и др. |
| `apache2` | 2.4.72-1~deb13u1 | веб-сервер Apache HTTP Server 2.4.72 (Debian) |

![Установленные пакеты и их версии](screenshots/06-packages-installed.png)

> Примечание: `ifconfig` и `apache2` находятся в каталоге `/usr/sbin`, которого нет в `PATH` обычного пользователя Debian. Поэтому они вызваны с полным путём (`/usr/sbin/ifconfig`, `/usr/sbin/apache2`); с `sudo` или от root они доступны и по имени. Команда `netstat` из пакета `net-tools` в Debian 13 лежит в `/usr/bin/netstat` и доступна обычному пользователю (но PID и имена процессов она показывает только при запуске с `sudo`).

### 1.3. Bash-скрипт автоматической установки пакетов

**Задание:** создать bash-скрипт, который устанавливает все перечисленные выше пакеты.

**Что делаем.** Создаём скрипт `/usr/local/bin/install_packages.sh` (исходник также приложен в [`scripts/install_packages.sh`](scripts/install_packages.sh)):

```bash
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
```

Делаем скрипт исполняемым и проверяем синтаксис:

```bash
sudo chmod +x /usr/local/bin/install_packages.sh
bash -n /usr/local/bin/install_packages.sh && echo "синтаксис в порядке"
```

Разбор логики скрипта:

| Строки | Что делают |
|---|---|
| `PACKAGES="vim curl net-tools apache2"` | список пакетов в одной переменной — легко изменить состав |
| `if [ "$(id -u)" -ne 0 ]` | проверка, что скрипт запущен от root (через `sudo`); иначе — сообщение и выход с кодом 1 |
| `apt-get update` | обновляет списки пакетов из репозиториев `/etc/apt/sources.list` |
| `apt-get install -y $PACKAGES` | устанавливает все пакеты из списка без интерактивного подтверждения (`-y`) |
| `dpkg -l $PACKAGES \| grep '^ii'` | выводит только фактически установленные пакеты (статус `ii`) для проверки |

![Исходный код скрипта install_packages.sh с нумерацией строк](screenshots/07-install-script-source.png)

Запускаем скрипт:

```bash
sudo /usr/local/bin/install_packages.sh
```

Так как пакеты уже были установлены в п. 1.2, скрипт отработал идемпотентно: `apt-get update` прошёл, а `apt-get install` сообщил по каждому пакету «Уже установлен пакет … самой новой версии», в конце — проверка `dpkg -l`: все четыре пакета в состоянии `ii`. Если бы пакеты отсутствовали, этот же скрипт установил бы их.

![Запуск install_packages.sh: пакеты уже установлены, проверка dpkg -l](screenshots/08-install-script-run.png)

---

## 2. Работа с системными службами

### 2.1. Автозапуск Apache и SSH при старте системы

**Задание:** настроить автозапуск Apache и SSH при старте системы.

**Теория.** В Debian системными службами управляет `systemd`. Каждая служба описывается unit-файлом (например, `/usr/lib/systemd/system/apache2.service`). Автозапуск при старте системы обеспечивается символической ссылкой в каталоге `multi-user.target.wants` (создаётся командой `systemctl enable`). При установке пакета `apache2` менеджер пакетов сам включает службу и запускает её; служба `ssh` была включена ранее (лабораторная №1).

**Что делаем.** Проверяем состояние и автозапуск служб:

```bash
systemctl status apache2 --no-pager -n 0 | head -6
systemctl status ssh --no-pager -n 0 | head -6
systemctl is-enabled apache2; systemctl is-enabled ssh
```

Вывод:

- `apache2.service` — `Loaded: loaded (/usr/lib/systemd/system/apache2.service; enabled; preset: enabled)`, `Active: active (running) since Wed 2026-12-23 10:01:05 MSK`, `Main PID: 4097 (apache2)`;
- `ssh.service` — `loaded (/usr/lib/systemd/system/ssh.service; enabled; preset: enabled)`, `Active: active (running) since Wed 2026-12-23 02:49:29 MSK`;
- `systemctl is-enabled apache2` → `enabled`, `systemctl is-enabled ssh` → `enabled`.

Обе службы работают и включены в автозапуск.

![Статус и автозапуск служб apache2 и ssh](screenshots/09-services-status.png)

> Служба `cron` (планировщик заданий) также активна и включена в автозагрузку — она понадобится в п. 2.3.

### 2.2. Управление службами командами systemctl

**Задание:** использовать команды `systemctl` для включения, отключения и проверки статуса сервисов.

**Что делаем.** На примере `apache2` выполняем основные операции: остановка, проверка, запуск, отключение автозапуска, проверка, включение автозапуска, перезапуск.

```bash
sudo systemctl stop apache2        # остановить службу
systemctl is-active apache2        # → inactive
sudo systemctl start apache2       # запустить службу
systemctl is-active apache2        # → active
sudo systemctl disable apache2     # отключить автозапуск
systemctl is-enabled apache2       # → disabled
sudo systemctl enable apache2      # включить автозапуск
systemctl is-enabled apache2       # → enabled
sudo systemctl restart apache2     # перезапустить службу
systemctl is-active apache2        # → active
```

Результаты по шагам:

| Команда | Вывод / результат |
|---|---|
| `sudo systemctl stop apache2` | служба остановлена |
| `systemctl is-active apache2` | `inactive` |
| `sudo systemctl start apache2` | служба запущена |
| `systemctl is-active apache2` | `active` |
| `sudo systemctl disable apache2` | `Removed '/etc/systemd/system/multi-user.target.wants/apache2.service'` |
| `systemctl is-enabled apache2` | `disabled` |
| `sudo systemctl enable apache2` | `Created symlink '/etc/systemd/system/multi-user.target.wants/apache2.service' → '/usr/lib/systemd/system/apache2.service'` |
| `systemctl is-enabled apache2` | `enabled` |
| `sudo systemctl restart apache2` | перезапуск без вывода |
| `systemctl is-active apache2` | `active` |

После опытов служба снова включена в автозапуск (`enabled`) и работает (`active`).

![Демонстрация systemctl: stop, start, disable, enable, restart](screenshots/10-systemctl-management.png)

**Шпаргалка по командам systemctl:**

| Команда | Назначение |
|---|---|
| `systemctl status <служба>` | подробный статус: загружена ли, активна, с какого времени, PID, последние строки журнала |
| `systemctl is-active <служба>` | кратко: `active` / `inactive` / `failed` |
| `systemctl is-enabled <служба>` | включён ли автозапуск: `enabled` / `disabled` / `static` |
| `sudo systemctl start <служба>` | запустить сейчас |
| `sudo systemctl stop <служба>` | остановить сейчас |
| `sudo systemctl restart <служба>` | перезапустить (stop + start) |
| `sudo systemctl reload <служба>` | перечитать конфигурацию без остановки |
| `sudo systemctl enable <служба>` | включить автозапуск при старте системы |
| `sudo systemctl disable <служба>` | отключить автозапуск |
| `sudo systemctl enable --now <служба>` | включить автозапуск и сразу запустить |
| `systemctl list-units --type=service --state=running` | список работающих служб |
| `systemctl list-unit-files --state=enabled` | список служб, включённых в автозапуск |
| `sudo systemctl mask <служба>` | полностью запретить запуск службы (даже вручную) |

Проверяем, что Apache действительно отвечает по HTTP:

```bash
curl -sI http://localhost/ | head -5
curl -s http://localhost/ | grep -i -m2 -E '<title>|<h1>'
```

Вывод: `HTTP/1.1 200 OK`, `Server: Apache/2.4.72 (Debian)`, заголовок страницы `<title>Apache2 Debian Default Page: It works</title>`. Дополнительно с хоста проверено `curl http://172.27.22.26/` (до настройки статического IP) — `HTTP 200`, 10703 байта.

![Проверка работы Apache через curl: HTTP 200 OK, страница «It works»](screenshots/11-apache-http-check.png)

### 2.3. Ежедневный перезапуск Apache через cron

**Задание:** настроить ежедневный перезапуск Apache с использованием `cron`.

**Теория.** `cron` — демон, который запускает задания по расписанию. Задания можно хранить:
- в личных crontab-файлах пользователей (редактируются `crontab -e`, просмотр `crontab -l`; файлы лежат в `/var/spool/cron/crontabs/`);
- в системном каталоге `/etc/cron.d/` — файлы с именем задания; в них есть дополнительное поле — имя пользователя, от которого выполняется команда;
- в каталогах `/etc/cron.hourly/`, `/etc/cron.daily/` и т.д. (скрипты, запускаемые периодически через `anacron`/`run-parts`).

Формат строки в `/etc/cron.d/<имя>`:

```text
минута час день_месяца месяц день_недели пользователь команда
0      3   *    *     *             root       systemctl restart apache2
```

`0 3 * * *` означает «каждый день в 03:00». Для `/etc/cron.d` файл должен принадлежать `root` и иметь права не шире `644` (не быть доступным на запись группе и остальным), иначе cron его проигнорирует.

**Что делаем.** Сначала убеждаемся, что заданий ещё нет, а служба `cron` активна:

```bash
crontab -l
ls -l /etc/cron.d/
```

Вывод: `no crontab for zayka`; в `/etc/cron.d/` были только `anacron` и `e2scrub_all`.

Создаём системное задание `/etc/cron.d/apache2-restart`:

```bash
sudo tee /etc/cron.d/apache2-restart > /dev/null <<'EOF'
# Ежедневный перезапуск веб-сервера Apache в 03:00
SHELL=/bin/sh
PATH=/usr/local/sbin:/usr/local/bin:/sbin:/bin:/usr/sbin:/usr/bin

# мин час день месяц день_недели пользователь команда
0 3 * * * root systemctl restart apache2 >> /var/log/apache2-restart.log 2>&1
EOF
sudo chmod 644 /etc/cron.d/apache2-restart
```

Проверяем:

```bash
ls -l /etc/cron.d/
cat /etc/cron.d/apache2-restart
```

Файл `apache2-restart` принадлежит `root:root`, права `-rw-r--r--` (644). В файле заданы переменные окружения `SHELL` и `PATH` (cron запускает задания с минимальным окружением, поэтому `PATH` с `/usr/sbin`, где находится `systemctl`, задаётся явно) и строка расписания `0 3 * * * root systemctl restart apache2 >> /var/log/apache2-restart.log 2>&1` — ежедневно в 03:00 от имени `root` перезапустить Apache, вывод команды дописывать в журнал `/var/log/apache2-restart.log`.

![Файл задания cron /etc/cron.d/apache2-restart](screenshots/12-cron-file.png)

**Проверка, что cron действительно выполняет задание.** Ждать 03:00 неудобно, поэтому временно создадим тестовое задание с той же командой, но с расписанием «каждую минуту» (`* * * * *`), и убедимся, что Apache перезапустился (файл `zz-lab3-test` был создан и после проверки удалён; в отчёт он не входит):

```bash
# временное тестовое задание (после проверки удалено)
sudo tee /etc/cron.d/zz-lab3-test > /dev/null <<'EOF'
SHELL=/bin/sh
PATH=/usr/local/sbin:/usr/local/bin:/sbin:/bin:/usr/sbin:/usr/bin
* * * * * root systemctl restart apache2 >> /var/log/apache2-restart.log 2>&1
EOF
sudo chmod 644 /etc/cron.d/zz-lab3-test
```

Через минуту проверяем журнал cron, время запуска Apache и появившийся лог:

```bash
sudo journalctl -u cron --no-pager -n 5 -o short-iso | tail -4
systemctl show apache2 -p MainPID -p ExecMainStartTimestamp
ls -l /var/log/apache2-restart.log
```

Результат:

```text
2026-12-23T10:14:01+03:00 2zayka CRON[6147]: pam_unix(cron:session): session opened for user root(uid=0) by root(uid=0)
2026-12-23T10:14:01+03:00 2zayka CRON[6149]: (root) CMD (systemctl restart apache2 >> /var/log/apache2-restart.log 2>&1)
2026-12-23T10:14:01+03:00 2zayka CRON[6147]: pam_unix(cron:session): session closed for user root
MainPID=6160
ExecMainStartTimestamp=Wed 2026-12-23 10:14:01 MSK
-rw-r--r-- 1 root root 0 дек 23 10:14 /var/log/apache2-restart.log
```

До запуска задания Apache имел PID 5742 и время старта 10:05:02 (после ручного `systemctl restart`). В 10:14:01 cron выполнил команду `systemctl restart apache2 >> /var/log/apache2-restart.log 2>&1`, Apache получил новый PID 6160 и время старта 10:14:01, создан лог-файл `/var/log/apache2-restart.log`. Значит, задание составлено правильно и cron его выполняет.

![Cron выполнил задание: запись в журнале cron и новый PID Apache (6160, 10:14:01)](screenshots/13-cron-job-executed.png)

После проверки временное задание удалено:

```bash
sudo rm -f /etc/cron.d/zz-lab3-test
ls -l /etc/cron.d/
```

В каталоге осталось только постоянное задание `apache2-restart` (и штатные `anacron`, `e2scrub_all`).

---

## 3. Конфигурация сети

### 3.1. Исходная конфигурация и подготовка NetworkManager

**Задание:** изучить файл `/etc/network/interfaces` и настроить параметры сети; настроить статический IP-адрес для виртуальной машины.

**Теория.** В Debian есть два распространённых способа конфигурировать сеть:
- **NetworkManager** (графические «Настройки» и `nmcli`) — используется в этой ВМ по умолчанию: профили `Bridged` (enp0s3) и `NAT` (enp0s8) хранятся в `/etc/NetworkManager/system-connections/`;
- **ifupdown** — классический способ через файл `/etc/network/interfaces` и команды `ifup`/`ifdown`.

Сначала смотрим исходный файл `/etc/network/interfaces`:

```bash
cat /etc/network/interfaces
ls -la /etc/network/interfaces.d/
```

Исходный файл содержит только `source /etc/network/interfaces.d/*` и заглушку для loopback:

```text
auto lo
iface lo inet loopback
```

Каталог `/etc/network/interfaces.d/` пуст. То есть интерфейс `enp0s3` в этом файле не описан — им управляет NetworkManager. Делаем резервную копию файла:

```bash
sudo cp /etc/network/interfaces /etc/network/interfaces.bak
```

![Исходный /etc/network/interfaces (только loopback)](screenshots/14-interfaces-before.png)

Чтобы `ifupdown` и NetworkManager не конфликтовали за один интерфейс, выводим `enp0s3` из управления NetworkManager. Для этого создаём файл `/etc/NetworkManager/conf.d/99-unmanaged-enp0s3.conf`:

```bash
sudo tee /etc/NetworkManager/conf.d/99-unmanaged-enp0s3.conf > /dev/null <<'EOF'
# Интерфейсом enp0s3 управляет ifupdown (/etc/network/interfaces)
[keyfile]
unmanaged-devices=interface-name:enp0s3
EOF
sudo chmod 644 /etc/NetworkManager/conf.d/99-unmanaged-enp0s3.conf
sudo systemctl reload NetworkManager
nmcli device status
```

После перезагрузки конфигурации NetworkManager выводит:

```text
DEVICE  TYPE      STATE                 CONNECTION
enp0s8  ethernet  подключено            NAT
lo      loopback  подключено (внешнее)  lo
enp0s3  ethernet  без управления        --
```

Интерфейс `enp0s3` больше не управляется NetworkManager (при этом он опустился — `DOWN`), а NAT-интерфейс `enp0s8` с профилем `NAT` остался подключён. SSH-доступ к ВМ через NAT-проброс `127.0.0.1:2222` продолжает работать.

### 3.2. Настройка статического IP в /etc/network/interfaces

**Что делаем.** Записываем в `/etc/network/interfaces` описание статического адреса для `enp0s3`:

```bash
sudo tee /etc/network/interfaces > /dev/null <<'EOF'
# /etc/network/interfaces — конфигурация сети Debian (ifupdown)
# Интерфейс enp0s3 (сетевой мост VirtualBox) — статический IP-адрес

# Петлевой интерфейс
auto lo
iface lo inet loopback

# Основной сетевой интерфейс: статический адрес 172.27.22.200/24
auto enp0s3
iface enp0s3 inet static
    address 172.27.22.200
    netmask 255.255.255.0
    gateway 172.27.22.1
    metric 300
    dns-nameservers 10.0.3.3 8.8.8.8
EOF
sudo chmod 644 /etc/network/interfaces
```

Разбор директив:

| Директива | Значение |
|---|---|
| `auto lo` / `iface lo inet loopback` | петлевой интерфейс `127.0.0.1` поднимается автоматически |
| `auto enp0s3` | интерфейс `enp0s3` поднимается автоматически при загрузке системы (командой `ifup -a`) |
| `iface enp0s3 inet static` | для `enp0s3` используется IPv4-адресация, адрес задаётся статически (а не по DHCP) |
| `address 172.27.22.200` | статический IP-адрес виртуальной машины |
| `netmask 255.255.255.0` | маска подсети `/24` |
| `gateway 172.27.22.1` | шлюз по умолчанию — адрес Wi-Fi-роутера, в сети которого находится хост (и, следовательно, bridged-адаптер ВМ) |
| `metric 300` | метрика маршрута по умолчанию через этот шлюз. У NAT-маршрута метрика 100, поэтому интернет-трафик по умолчанию идёт через NAT; при недоступности NAT маршрут через `enp0s3` остаётся резервным |
| `dns-nameservers 10.0.3.3 8.8.8.8` | DNS-серверы (применяются при установленном пакете `resolvconf`; см. примечание ниже) |

Выбранный адрес `172.27.22.200` свободен: до настройки он не отвечал на ping и отсутствовал в ARP-таблице хоста (в сети были только шлюз `172.27.22.1` и сама ВМ `172.27.22.26`).

![Итоговый файл /etc/network/interfaces со статической конфигурацией](screenshots/15-interfaces-static.png)

Применяем конфигурацию командой `ifup`:

```bash
sudo ifup enp0s3
```

При повторном применении после правки файла использовалось:

```bash
sudo ifdown enp0s3; sleep 1; sudo ifup enp0s3
```

(`ifdown` вывел `RTNETLINK answers: No such process` — маршрут через `enp0s3` уже был заменён при смене конфигурации; после `ifup` адрес и маршруты применились корректно.)

> **Важное наблюдение о метрике.** В первой попытке строка `metric 300` отсутствовала. Тогда `ifup` добавил маршрут по умолчанию `default via 172.27.22.1 dev enp0s3 onlink` с метрикой **0**, он стал приоритетнее NAT-маршрута (метрика 100), и интернет через bridged-шлюз перестал работать: `ping 8.8.8.8` не проходил, `curl` и DNS не отвечали (хотя шлюз `172.27.22.1` и адрес `172.27.22.200` были доступны, SSH и Apache по статическому адресу работали). Дело в том, что сеть `172.27.22.0/24` — раздача Wi-Fi с телефона, и её шлюз не маршрутизирует интернет для этого адреса. После добавления `metric 300` маршрут через NAT (`10.0.3.2`, метрика 100) снова стал основным, и доступ в интернет восстановился. Поэтому в итоговом файле `metric 300` обязателен.

> **Примечание о DNS.** Строка `dns-nameservers` в `/etc/network/interfaces` обрабатывается механизмом `resolvconf`, который в данной ВМ не установлен. Поэтому `/etc/resolv.conf` по-прежнему формируется NetworkManager для NAT-подключения (nameserver `213.87.211.20`, `213.87.74.21`, `fd17:625c:f037:3::3`), и разрешение имён работает через NAT. Чтобы `dns-nameservers` из файла применялся, нужно установить пакет `resolvconf`.

### 3.3. Проверка сетевой конфигурации: ifconfig, ip, ping

**Задание:** проверить сетевую конфигурацию с использованием команд `ifconfig`, `ip`, `ping`.

**Что делаем.** Проверяем назначенный адрес утилитой `ifconfig` из пакета `net-tools`:

```bash
/usr/sbin/ifconfig enp0s3
/usr/sbin/ifconfig lo
```

Вывод для `enp0s3`: `flags=4163<UP,BROADCAST,RUNNING,MULTICAST>`, `inet 172.27.22.200 netmask 255.255.255.0 broadcast 172.27.22.255`, `inet6 fe80::a00:27ff:fedc:4466 prefixlen 64 scopeid 0x20<link>`, `ether 08:00:27:dc:44:66`, счётчики RX/TX пакетов. Для `lo`: `inet 127.0.0.1 netmask 255.0.0.0`.

![Проверка адресов командой ifconfig](screenshots/16-ifconfig.png)

Проверяем ту же информацию современной утилитой `ip` из пакета `iproute2`:

```bash
ip addr show enp0s3
ip route
```

Вывод `ip addr show enp0s3`:

```text
2: enp0s3: <BROADCAST,MULTICAST,UP,LOWER_UP> mtu 1500 qdisc fq_codel state UP group default qlen 1000
    link/ether 08:00:27:dc:44:66 brd ff:ff:ff:ff:ff:ff
    altname enx080027dc4466
    inet 172.27.22.200/24 brd 172.27.22.255 scope global enp0s3
       valid_lft forever preferred_lft forever
    inet6 fe80::a00:27ff:fedc:4466/64 scope link proto kernel_ll
```

Вывод `ip route`:

```text
default via 10.0.3.2 dev enp0s8 proto dhcp src 10.0.3.15 metric 100
default via 172.27.22.1 dev enp0s3 metric 300 onlink
10.0.3.0/24 dev enp0s8 proto kernel scope link src 10.0.3.15 metric 100
172.27.22.0/24 dev enp0s3 proto kernel scope link src 172.27.22.200
```

Статический адрес `172.27.22.200/24` назначен на `enp0s3`, маршрут по умолчанию — через NAT (`10.0.3.2`, метрика 100), резервный — через `172.27.22.1` (метрика 300).

![Проверка адреса и маршрутов командами ip](screenshots/17-ip-addr-route.png)

Проверяем связность командой `ping`:

```bash
ping -c 3 172.27.22.1
ping -c 3 8.8.8.8
ping -c 3 deb.debian.org
```

Результаты:

| Цель | Результат |
|---|---|
| `172.27.22.1` (шлюз bridged-сети) | 3 отправлено, 3 получено, 0% потерь, rtt 1.32–1.81 мс |
| `8.8.8.8` (внешний IP через NAT) | 3 отправлено, 3 получено, 0% потерь, rtt 144–167 мс |
| `deb.debian.org` (имя → `debian.map.fastlydns.net`, 146.75.118.132) | 3 отправлено, 3 получено, 0% потерь, rtt 153–213 мс |

Шлюз, внешний IP и доменное имя доступны — сеть настроена правильно, DNS работает. Дополнительно с хост-компьютера проверено: `ping 172.27.22.200` — 2 из 2, `curl http://172.27.22.200/` — HTTP 200, `ssh zayka@172.27.22.200` по ключу — успешный вход.

![Проверка связности командой ping: шлюз, 8.8.8.8, deb.debian.org](screenshots/18-ping-check.png)

---

## 4. Диагностика сетевых проблем

**Задание:** использовать команды `traceroute`, `netstat`, `ss` для диагностики сетевых проблем; объяснить смысл команд и примеры использования.

### 4.1. traceroute

**Назначение.** `traceroute` показывает **маршрут следования пакетов** до заданного узла: список промежуточных маршрутизаторов (хопов) и время отклика каждого. Как работает: утилита отправляет пакеты с последовательно увеличивающимся временем жизни TTL (1, 2, 3, …). Когда TTL истекает на очередном маршрутизаторе, тот отвечает сообщением ICMP Time Exceeded, и `traceroute` узнаёт его адрес. По полученному списку хопов можно понять, **на каком участке** сети теряются пакеты или возникает задержка (обрыв связи, неверный шлюз, недоступный промежуточный узел).

**Что делаем.** Проверяем маршрут до внешнего узла `8.8.8.8`, до локального шлюза и до `ya.ru`:

```bash
traceroute -n -q 1 -w 2 -m 15 8.8.8.8
traceroute -n -q 1 -w 2 -m 10 172.27.22.1
traceroute -n -q 1 -w 2 -m 10 ya.ru
```

Вывод:

```text
traceroute to 8.8.8.8 (8.8.8.8), 15 hops max, 60 byte packets
 1  10.0.3.2  0.353 ms
 2  10.0.3.2  1.947 ms

traceroute to 172.27.22.1 (172.27.22.1), 10 hops max, 60 byte packets
 1  172.27.22.1  2.049 ms

traceroute to ya.ru (77.88.55.242), 10 hops max, 60 byte packets
 1  10.0.3.2  0.225 ms
 2  10.0.3.2  1.681 ms
```

**Как читать результат.** Первый хоп — шлюз по умолчанию NAT VirtualBox `10.0.3.2` (0.2–0.4 мс). Далее до внешних узлов видны только первые хопы (второй хоп снова показывает `10.0.3.2`), а дальнейшие строки отсутствуют. Это особенность **NAT-режима VirtualBox**: встроенный NAT-маршрутизатор не пропускает сообщения ICMP Time Exceeded от внешних узлов, поэтому реальные промежуточные маршрутизаторы провайдера не видны. До локального шлюза `172.27.22.1` (bridged-сеть) маршрут — ровно один хоп `172.27.22.1` (2 мс), что подтверждает прямую связность с ним. Имя `ya.ru` успешно разрешилось в `77.88.55.242`, т.е. DNS работает.

![Вывод traceroute: до 8.8.8.8, до шлюза 172.27.22.1 и до ya.ru](screenshots/19-traceroute.png)

**Примеры использования и параметры:**

```bash
traceroute 8.8.8.8                  # обычный запуск (с разрешением имён)
traceroute -n 8.8.8.8               # -n: не разрешать имена, только IP-адреса
traceroute -m 15 host               # -m: максимальное число хопов (TTL)
traceroute -q 1 host                # -q: число проб на один хоп (по умолчанию 3)
traceroute -w 2 host                # -w: время ожидания ответа, с
traceroute -I host                  # -I: использовать ICMP Echo (как ping) вместо UDP
traceroute -T -p 80 host            # -T: TCP SYN на указанный порт (обход блокировки UDP/ICMP)
traceroute -f 5 host                # -f: начать с 5-го хопа
traceroute -i enp0s3 host           # -i: через указанный интерфейс
```

![Справка команды traceroute](screenshots/23-help-traceroute.png)

### 4.2. netstat

**Назначение.** `netstat` — утилита из пакета `net-tools` для вывода сетевой информации из ядра: **открытых портов и соединений**, **таблицы маршрутизации**, **статистики интерфейсов** и др.

**Что делаем.** Смотрим прослушиваемые TCP/UDP-порты с указанием программ и PID (для этого нужен `sudo`, иначе имена процессов скрыты):

```bash
sudo netstat -tulpn | head -14
```

Вывод (только серверные сокеты, состояние LISTEN/UNCONN):

| Proto | Локальный адрес | Состояние | PID/Программа | Что это |
|---|---|---|---|---|
| tcp | 127.0.0.1:631 | LISTEN | 2599/cupsd | служба печати CUPS (только localhost) |
| tcp | 0.0.0.0:22 | LISTEN | 862/sshd | SSH-сервер на всех IPv4-интерфейсах |
| tcp6 | [::1]:631 | LISTEN | 2599/cupsd | CUPS на IPv6 loopback |
| tcp6 | :::80 | LISTEN | 6160, 6162, 6163/apache2 | веб-сервер Apache на порту 80 (IPv6-сокет `::` принимает и IPv4) |
| tcp6 | :::22 | LISTEN | 862/sshd | SSH-сервер на IPv6 |
| udp | 0.0.0.0:41884, 0.0.0.0:5353, [::]:5353, [::]:56780 | UNCONN | 711/avahi-daemon | служба обнаружения сервисов mDNS |

Видно, что Apache (PID 6160 — тот самый, что был перезапущен cron в п. 2.3) слушает порт 80, `sshd` — порт 22, других неожиданных открытых портов нет.

![Список прослушиваемых портов: sudo netstat -tulpn](screenshots/20-netstat-ports.png)

Смотрим таблицу маршрутизации и статистику интерфейсов:

```bash
netstat -rn
netstat -i
```

Вывод `netstat -rn` (числовая таблица маршрутизации):

```text
Kernel IP routing table
Destination     Gateway         Genmask         Flags   MSS Window  irtt Iface
0.0.0.0         10.0.3.2        0.0.0.0         UG        0 0          0 enp0s8
0.0.0.0         172.27.22.1     0.0.0.0         UG        0 0          0 enp0s3
10.0.3.0        0.0.0.0         255.255.255.0   U         0 0          0 enp0s8
172.27.22.0     0.0.0.0         255.255.255.0   U         0 0          0 enp0s3
```

Два маршрута по умолчанию (`Destination 0.0.0.0`, флаг `UG` — Up + Gateway): через NAT `10.0.3.2` на `enp0s8` и через `172.27.22.1` на `enp0s3`; два прямых маршрута в локальные подсети (`U`).

Вывод `netstat -i` (таблица интерфейсов): `enp0s3` MTU 1500, RX-OK 776, TX-OK 396, TX-DRP 12; `enp0s8` MTU 1500, RX-OK 236539, TX-OK 91122; `lo` MTU 65536, RX-OK/TX-OK 54. Столбцы RX-ERR/TX-ERR/RX-DRP равны нулю — ошибок приёма/передачи нет; флаг `BMRU` — broadcast, multicast, running, up.

![Таблица маршрутизации и интерфейсы: netstat -rn и netstat -i](screenshots/21-netstat-routes-interfaces.png)

**Примеры использования и параметры netstat:**

| Параметр | Назначение |
|---|---|
| `-t` / `-u` | только TCP / только UDP |
| `-l` | только прослушиваемые (LISTEN) сокеты |
| `-p` | показать PID и имя программы (нужен root) |
| `-n` | числовой вывод (не разрешать имена и порты) |
| `-a` | все сокеты, включая ожидающие подключения |
| `-r` | таблица маршрутизации (`-rn` — в числовом виде) |
| `-i` | таблица сетевых интерфейсов и счётчики |
| `-s` | статистика по протоколам |
| `-c` | периодически повторять вывод (обновление) |
| `-W` / `-e` | расширенный формат (не обрезать имена / дополнительная информация) |

```bash
netstat -tulpn                 # какие порты открыты и какими программами
netstat -rn                    # таблица маршрутизации
netstat -i                     # состояние интерфейсов, ошибки RX/TX
netstat -s                     # статистика TCP/IP
netstat -antp                  # все TCP-соединения с процессами
```

### 4.3. ss

**Назначение.** `ss` (socket statistics) — современная утилита из пакета `iproute2`, которая пришла на смену `netstat`. Она читает информацию о сокетах напрямую из ядра (через netlink), работает быстрее `netstat` и по умолчанию показывает больше полей (Netid, State, Recv-Q, Send-Q). Синтаксис параметров похож: `-t` TCP, `-u` UDP, `-l` listening, `-p` process, `-n` numeric.

**Что делаем.** Смотрим прослушиваемые сокеты с процессами:

```bash
sudo ss -tulpn | head -12
```

Вывод (фрагмент):

```text
Netid State  Recv-Q Send-Q Local Address:Port  Peer Address:PortProcess
udp   UNCONN 0      0            0.0.0.0:41884      0.0.0.0:*    users:(("avahi-daemon",pid=711,fd=14))
udp   UNCONN 0      0            0.0.0.0:5353       0.0.0.0:*    users:(("avahi-daemon",pid=711,fd=12))
udp   UNCONN 0      0               [::]:5353          [::]:*    users:(("avahi-daemon",pid=711,fd=13))
udp   UNCONN 0      0               [::]:56780         [::]:*    users:(("avahi-daemon",pid=711,fd=15))
tcp   LISTEN 0      4096       127.0.0.1:631        0.0.0.0:*    users:(("cupsd",pid=2599,fd=7))
tcp   LISTEN 0      128          0.0.0.0:22         0.0.0.0:*    users:(("sshd",pid=862,fd=6))
tcp   LISTEN 0      4096           [::1]:631           [::]:*    users:(("cupsd",pid=2599,fd=6))
tcp   LISTEN 0      511                *:80               *:*    users:(("apache2",pid=6163,fd=4),("apache2",pid=6162,fd=4),("apache2",pid=6160,fd=4))
tcp   LISTEN 0      128             [::]:22            [::]:*    users:(("sshd",pid=862,fd=7))
```

Вывод тот же, что дал `netstat -tulpn`: Apache слушает порт 80 (`*:80`, процессы 6160, 6162, 6163), `sshd` — порт 22, `cupsd` — `127.0.0.1:631`, `avahi-daemon` — UDP-порты 41884 и 5353. Без `sudo` имена процессов не отображаются (в столбце Process пусто).

![Прослушиваемые сокеты и процессы: sudo ss -tulpn](screenshots/22-ss-sockets.png)

**Примеры использования и параметры ss:**

```bash
ss -tulpn                     # все прослушиваемые TCP и UDP с процессами
ss -t -a                      # все TCP-соединения (LISTEN, ESTABLISHED, TIME-WAIT…)
ss -tan state established     # только установленные соединения
ss -tp                        # TCP-соединения с именами процессов
ss -lnp | grep :80            # кто слушает конкретный порт 80
ss -s                         # сводная статистика сокетов по протоколам
ss -i                         # внутренняя информация TCP (rtt, cwnd, ретрансмиссии)
ss -4 / ss -6                 # только IPv4 / только IPv6
ss -lun                       # прослушиваемые UDP-порты
```

![Справка команд netstat и ss](screenshots/24-help-netstat-ss.png)

### 4.4. Сравнение и примеры использования

| Команда | Пакет | Что показывает | Когда применять |
|---|---|---|---|
| `traceroute` | `traceroute` | маршрут до узла: промежуточные хопы и задержки | «не открывается сайт» — понять, на каком участке теряются пакеты; проверить, через какой шлюз идёт трафик |
| `netstat` | `net-tools` | сокеты и порты, маршруты, интерфейсы, статистика | классическая проверка: какие порты открыты, правильны ли маршруты, нет ли ошибок на интерфейсах |
| `ss` | `iproute2` | сокеты и порты (быстрее и подробнее, чем `netstat`) | современная замена `netstat`: «кто занял порт 80», установленные соединения, статистика сокетов |

**Типовые диагностические ситуации:**

| Проблема | Что проверить |
|---|---|
| Сайт недоступен, но ping проходит | `traceroute <узел>` — где обрывается маршрут; `ss -tulpn` — работает ли сервис и слушает ли порт; `curl -v` |
| «Address already in use» при запуске сервиса | `sudo ss -tulpn \| grep :<порт>` или `sudo netstat -tulpn \| grep :<порт>` — какая программа уже заняла порт |
| Нет интернета в ВМ | `ip route` / `netstat -rn` — есть ли маршрут по умолчанию и через какой шлюз; `ip -br addr` / `ifconfig` — назначен ли адрес; `ping <шлюз>` — доступен ли шлюз |
| Медленно работает сеть, потери | `netstat -i` — растут ли RX-ERR/TX-ERR/RX-DRP; `traceroute` — на каком хопе растёт задержка; `ss -ti` — ретрансмиссии TCP |
| Сервис не отвечает снаружи | `systemctl status <служба>`, `sudo ss -tulpn` — слушает ли служба нужный интерфейс (например, `127.0.0.1` доступен только локально, `0.0.0.0` — со всех адресов) |

---

## 5. Проверка после перезагрузки и итоги

**Что делаем.** Перезагружаем виртуальную машину и проверяем, что все настройки сохранились и применяются автоматически.

```bash
sudo reboot
```

После загрузки (вход в ВМ по SSH через NAT-проброс):

```bash
uptime -p; hostname
ip -br addr
ip route
```

Результат: `up 4 minutes`, `2zayka`; `enp0s3 UP 172.27.22.200/24` — статический адрес применён автоматически благодаря строке `auto enp0s3` в `/etc/network/interfaces` (файл состояния `/run/network/ifstate`: `lo=lo`, `enp0s3=enp0s3`); `enp0s8 UP 10.0.3.15/24` — NAT-интерфейс поднят NetworkManager. Маршруты: `default via 10.0.3.2 dev enp0s8 … metric 100` и `default via 172.27.22.1 dev enp0s3 metric 300 onlink`.

![Сетевое состояние после перезагрузки: статический адрес и маршруты сохранились](screenshots/25-after-reboot-network.png)

Проверяем службы и работу веб-сервера по статическому адресу:

```bash
for s in apache2 ssh cron; do printf "%-8s active=%-8s enabled=%s\n" $s "$(systemctl is-active $s)" "$(systemctl is-enabled $s)"; done
curl -sI http://172.27.22.200/ | head -3
```

Вывод:

```text
apache2  active=active   enabled=enabled
ssh      active=active   enabled=enabled
cron     active=active   enabled=enabled
HTTP/1.1 200 OK
Date: Wed, 23 Dec 2026 07:36:42 GMT
Server: Apache/2.4.72 (Debian)
```

Все три службы после перезагрузки автоматически активны и включены в автозапуск; Apache отвечает HTTP 200 по статическому адресу `172.27.22.200`. С хост-компьютера также проверено: `ping 172.27.22.200` — 2 из 2, `curl http://172.27.22.200/` — HTTP 200, `ssh zayka@172.27.22.200` по ключу — успешный вход.

![Службы active/enabled и ответ Apache HTTP 200 по статическому адресу после перезагрузки](screenshots/26-after-reboot-services.png)

### Итоги

Все пункты лабораторной работы выполнены:

- [x] **Репозитории.** Файл `/etc/apt/sources.list` настроен: официальные репозитории Debian (`deb.debian.org` — trixie, trixie-updates; `security.debian.org` — trixie-security; компоненты `main contrib non-free non-free-firmware`) и зеркало Яндекса (`mirror.yandex.ru`). `sudo apt-get update` прошёл без ошибок.
- [x] **Пакеты.** Установлены `vim` 9.1, `curl` 8.14.1 (уже был), `net-tools` 2.10, `apache2` 2.4.72. Проверено `dpkg -l` и версиями программ.
- [x] **Скрипт.** Создан `/usr/local/bin/install_packages.sh` (bash), который обновляет списки пакетов, устанавливает `vim curl net-tools apache2` и проверяет результат. Скрипт проверен на синтаксис (`bash -n`) и запущен (`sudo /usr/local/bin/install_packages.sh`). Исходник приложен в [`scripts/install_packages.sh`](scripts/install_packages.sh).
- [x] **Автозапуск Apache и SSH.** Обе службы `enabled` и `active`; после перезагрузки поднимаются автоматически.
- [x] **Команды systemctl.** Продемонстрированы `status`, `is-active`, `is-enabled`, `stop`, `start`, `disable`, `enable`, `restart`; в отчёте — шпаргалка по командам.
- [x] **Ежедневный перезапуск Apache через cron.** Создано задание `/etc/cron.d/apache2-restart` (`0 3 * * * root systemctl restart apache2 >> /var/log/apache2-restart.log 2>&1`, права `644`). Работа cron проверена временным заданием на каждую минуту: Apache перезапустился (PID 5742 → 6160, время старта 10:14:01), в журнале cron — запись о выполнении команды; временное задание удалено.
- [x] **Статический IP.** Интерфейс `enp0s3` выведен из управления NetworkManager (файл `99-unmanaged-enp0s3.conf`), в `/etc/network/interfaces` настроен статический адрес `172.27.22.200/24`, маска `255.255.255.0`, шлюз `172.27.22.1`, `metric 300`, DNS. Конфигурация применена `sudo ifup enp0s3`, сохраняется после перезагрузки.
- [x] **Проверка сети.** `ifconfig`, `ip addr`, `ip route`, `ping` (шлюз, 8.8.8.8, deb.debian.org) — всё работает; интернет идёт через NAT-маршрут (метрика 100), статический адрес доступен с хоста (ping, HTTP, SSH).
- [x] **Диагностика.** Выполнены `traceroute`, `netstat` (`-tulpn`, `-rn`, `-i`), `ss` (`-tulpn`); в отчёте объяснён смысл команд, разобраны выводы и приведены примеры использования с параметрами.

### Итоговое состояние системы

| Объект | Состояние |
|---|---|
| `/etc/apt/sources.list` | официальные репозитории Debian + зеркало Яндекса; резервная копия `/etc/apt/sources.list.bak` |
| Пакеты | `vim` 2:9.1.1230-2+deb13u2, `curl` 8.14.1-2+deb13u7, `net-tools` 2.10-1.3, `apache2` 2.4.72-1~deb13u1 — установлены (`ii`) |
| `/usr/local/bin/install_packages.sh` | скрипт установки пакетов, права `-rwxr-xr-x root:root` |
| `apache2.service` | `active (running)`, `enabled`, слушает порт 80, отвечает HTTP 200 «Apache2 Debian Default Page: It works» |
| `ssh.service` | `active (running)`, `enabled`, слушает порт 22 |
| `cron.service` | `active (running)`, `enabled` |
| `/etc/cron.d/apache2-restart` | `-rw-r--r-- root:root`, ежедневно в 03:00 `systemctl restart apache2 >> /var/log/apache2-restart.log 2>&1` |
| `/etc/NetworkManager/conf.d/99-unmanaged-enp0s3.conf` | `enp0s3` не управляется NetworkManager (`unmanaged-devices=interface-name:enp0s3`) |
| `/etc/network/interfaces` | `auto enp0s3`, `iface enp0s3 inet static`, `address 172.27.22.200`, `netmask 255.255.255.0`, `gateway 172.27.22.1`, `metric 300`, `dns-nameservers 10.0.3.3 8.8.8.8`; резервная копия `/etc/network/interfaces.bak` |
| Интерфейс `enp0s3` (bridged) | `UP`, `172.27.22.200/24`, MAC `08:00:27:dc:44:66`, поднимается при загрузке через ifupdown |
| Интерфейс `enp0s8` (NAT) | `UP`, `10.0.3.15/24` (DHCP, профиль `NAT` NetworkManager), шлюз `10.0.3.2` |
| Маршруты по умолчанию | через `10.0.3.2` dev `enp0s8` metric 100 (основной); через `172.27.22.1` dev `enp0s3` metric 300 onlink (резервный) |

### Важное замечание о статическом адресе

Статический адрес `172.27.22.200/24` и шлюз `172.27.22.1` выбраны для сети `172.27.22.0/24`, в которой находился основной компьютер во время выполнения работы (Wi-Fi-раздача). Если компьютер подключится к другой сети (например, снова к `192.168.1.0/24`), адрес и шлюз в `/etc/network/interfaces` нужно будет заменить на свободный адрес и шлюз новой сети, иначе bridged-связность пропадёт (NAT-интерфейс `enp0s8` и доступ по SSH через `127.0.0.1:2222` при этом продолжат работать).

Чтобы вернуть исходное управление сетью через NetworkManager (как было в лабораторной №1), достаточно выполнить:

```bash
sudo rm -f /etc/NetworkManager/conf.d/99-unmanaged-enp0s3.conf
sudo cp /etc/network/interfaces.bak /etc/network/interfaces
sudo ifdown enp0s3 2>/dev/null; sudo systemctl reload NetworkManager
```

После этого профиль `Bridged` снова будет управлять `enp0s3` по DHCP.

---
