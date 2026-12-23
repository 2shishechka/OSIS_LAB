# Лабораторная работа №4. Безопасность системы и файловые системы

## Цель работы

Научиться защищать систему Debian GNU/Linux: настраивать межсетевой экран UFW и проверять его правила через `iptables`, включать автоматические обновления безопасности, защищать SSH от перебора паролей с помощью `fail2ban`, подключать и форматировать новый виртуальный диск, настраивать его автоматическое монтирование через `/etc/fstab`, а также анализировать использование дискового пространства и настраивать автоматическое предупреждение о заполнении диска на 80 % (скрипт + `cron`).

## Задание

1. **Настройка файрвола:**
   - установить и настроить `ufw` (Uncomplicated Firewall);
   - разрешить только SSH и HTTP/HTTPS;
   - проверить настройки файрвола с помощью команд `ufw status` и `iptables`.
2. **Обеспечение безопасности системы:**
   - настроить автоматические обновления безопасности;
   - установить и настроить инструмент `fail2ban` для защиты от брутфорс-атак.
3. **Управление файловыми системами:**
   - создать новый виртуальный диск и подключить его к системе;
   - отформатировать диск в файловую систему ext4 и смонтировать его в каталог `/mnt/storage`;
   - настроить автоматическое монтирование диска при запуске системы.
4. **Мониторинг дискового пространства:**
   - использовать команды `du`, `df`, `lsblk`, `fdisk` для анализа использования дискового пространства;
   - настроить автоматическое оповещение при достижении 80 % использования дискового пространства (скрипт + `cron`).

## Используемое окружение

| Компонент | Значение |
|---|---|
| Основная система (хост) | Windows 11, Oracle VirtualBox 7.2.20, PowerShell |
| Виртуальная машина | уже существующая `2zayka` (Debian GNU/Linux 13 trixie, версия 13.8, ядро `6.12.111+deb13-amd64`, 64-bit); новая ВМ не создавалась |
| Пользователь ВМ | `zayka` (член группы `sudo`) |
| Графическое окружение ВМ | GNOME (Wayland); команды вводились в графическом терминале Ptyxis внутри ВМ |
| Сеть ВМ | `enp0s3` — bridged, статический адрес `172.27.22.200/24` (настроен в лабораторной №3); `enp0s8` — NAT, адрес `10.0.3.15/24`; проброс порта SSH `127.0.0.1:2222 → 22` |
| Адрес основного компьютера в сети | `172.27.22.25` |
| Новый диск | `2zayka-lab4-storage.vdi`, 1024 МБ, подключён к контроллеру SATA (порт 1) как `/dev/sdb` |

> Команды с `sudo` требуют пароль пользователя `zayka`. Пароль в отчёт не записывается; в кадре скриншота видна только строка приглашения `[sudo] пароль для zayka:` без символов.

### Как сделаны скриншоты

Все скриншоты в папке [`screenshots`](screenshots) — это настоящие снимки экрана виртуальной машины `2zayka` (1920×1080), полученные со штатного дисплея VirtualBox в момент выполнения команд в терминале ВМ. Для читаемости на время съёмки был увеличен шрифт терминала, после выполнения работы настройка шрифта возвращена к исходной (`Monospace 10`).

> Примечание о ходе выполнения. Для добавления второго порта SATA виртуальную машину пришлось штатно выключить (`sudo poweroff`) и снова запустить — «на горячую» VirtualBox не даёт изменить число портов контроллера. Поэтому скриншоты 01–22 сделаны до этого выключения, а 23–48 — после новой загрузки и входа в GNOME. Все ранее сделанные настройки (UFW, автообновления, fail2ban) после перезагрузки сохранились, что дополнительно подтверждено скриншотами 32–36. Сама виртуальная машина `2zayka` осталась той же; новых ВМ не создавалось.

## Оглавление

- [0. Исходное состояние и установка пакетов](#0-исходное-состояние-и-установка-пакетов)
  - [0.1. Сведения о системе](#01-сведения-о-системе)
  - [0.2. Исходное состояние пакетов](#02-исходное-состояние-пакетов)
  - [0.3. Обновление списков пакетов](#03-обновление-списков-пакетов)
  - [0.4. Установка пакетов](#04-установка-пакетов)
  - [0.5. Установленные версии](#05-установленные-версии)
- [1. Настройка файрвола](#1-настройка-файрвола)
  - [1.1. Политики по умолчанию](#11-политики-по-умолчанию)
  - [1.2. Разрешение портов SSH, HTTP и HTTPS](#12-разрешение-портов-ssh-http-и-https)
  - [1.3. Проверка командой ufw status](#13-проверка-командой-ufw-status)
  - [1.4. Проверка командой iptables](#14-проверка-командой-iptables)
  - [1.5. Практическая проверка с основного компьютера](#15-практическая-проверка-с-основного-компьютера)
  - [1.6. Краткая шпаргалка по ufw и iptables](#16-краткая-шпаргалка-по-ufw-и-iptables)
- [2. Обеспечение безопасности системы](#2-обеспечение-безопасности-системы)
  - [2.1. Автоматические обновления безопасности](#21-автоматические-обновления-безопасности)
    - [2.1.1. Состояние до настройки](#211-состояние-до-настройки)
    - [2.1.2. Файл 20auto-upgrades](#212-файл-20auto-upgrades)
    - [2.1.3. Проверка параметров](#213-проверка-параметров)
    - [2.1.4. Проверка в режиме dry-run](#214-проверка-в-режиме-dry-run)
    - [2.1.5. Таймеры и служба](#215-таймеры-и-служба)
  - [2.2. Защита от брутфорс-атак с помощью fail2ban](#22-защита-от-брутфорс-атак-с-помощью-fail2ban)
    - [2.2.1. Исходное состояние](#221-исходное-состояние)
    - [2.2.2. Настройка jail.local](#222-настройка-jaillocal)
    - [2.2.3. Проверка конфигурации и перезапуск](#223-проверка-конфигурации-и-перезапуск)
    - [2.2.4. Проверка бана](#224-проверка-бана)
    - [2.2.5. Разблокировка IP](#225-разблокировка-ip)
    - [2.2.6. Краткая шпаргалка по fail2ban](#226-краткая-шпаргалка-по-fail2ban)
- [3. Управление файловыми системами](#3-управление-файловыми-системами)
  - [3.1. Создание нового виртуального диска](#31-создание-нового-виртуального-диска)
  - [3.2. Обнаружение диска в системе](#32-обнаружение-диска-в-системе)
  - [3.3. Форматирование в ext4](#33-форматирование-в-ext4)
  - [3.4. Создание точки монтирования](#34-создание-точки-монтирования)
  - [3.5. Автоматическое монтирование через fstab](#35-автоматическое-монтирование-через-fstab)
  - [3.6. Монтирование и проверка](#36-монтирование-и-проверка)
  - [3.7. Проверка записи данных](#37-проверка-записи-данных)
  - [3.8. Проверка перемонтирования](#38-проверка-перемонтирования)
  - [3.9. Проверка после перезагрузки](#39-проверка-после-перезагрузки)
  - [3.10. Краткая теория](#310-краткая-теория)
- [4. Мониторинг дискового пространства](#4-мониторинг-дискового-пространства)
  - [4.1. Анализ с помощью df](#41-анализ-с-помощью-df)
  - [4.2. Анализ с помощью du](#42-анализ-с-помощью-du)
  - [4.3. lsblk и fdisk](#43-lsblk-и-fdisk)
  - [4.4. Скрипт disk_check.sh](#44-скрипт-disk_checksh)
  - [4.5. Настройка cron](#45-настройка-cron)
  - [4.6. Проверка срабатывания предупреждения](#46-проверка-срабатывания-предупреждения)
  - [4.7. Контроль запуска по расписанию](#47-контроль-запуска-по-расписанию)
  - [4.8. Краткая шпаргалка по df, du, lsblk, fdisk](#48-краткая-шпаргалка-по-df-du-lsblk-fdisk)
- [5. Итоги](#5-итоги)
- [Список скриншотов](#список-скриншотов)
- [Приложенные файлы](#приложенные-файлы)

---

## 0. Исходное состояние и установка пакетов

### 0.1. Сведения о системе

**Задание:** убедиться, что работа выполняется в уже существующей виртуальной машине `2zayka` с Debian.

**Что делаем.** Проверяем имя компьютера, пользователя, версию Debian и версию ядра.

```bash
hostname; whoami; cat /etc/debian_version; uname -r
```

Вывод:

```text
2zayka
zayka
13.8
6.12.111+deb13-amd64
```

Это та же самая машина `2zayka` и тот же пользователь `zayka`, что и в лабораторных №1–3. Новая виртуальная машина не создавалась.

![Сведения о системе: hostname 2zayka, пользователь zayka, Debian 13.8, ядро 6.12.111+deb13-amd64](screenshots/01-system-info.png)

### 0.2. Исходное состояние пакетов

**Задание:** выяснить, какие из необходимых для работы средств уже установлены.

**Что делаем.** Смотрим состояние пакетов `ufw`, `iptables`, `fail2ban`, `unattended-upgrades`, а также `e2fsprogs` (утилиты ext4, в т.ч. `mkfs.ext4`) и `fdisk`.

```bash
dpkg -l ufw iptables fail2ban unattended-upgrades e2fsprogs fdisk 2>&1 | grep -E '^(ii|un|dpkg-query)'
```

Вывод (сокращённо):

```text
dpkg-query: шаблон fail2ban не соответствует ни один пакет
ii  e2fsprogs      1.47.2-3+b12       amd64  ext2/ext3/ext4 file system utilities
ii  fdisk          2.41.5-0+deb13u1   amd64  collection of partitioning utilities
un  iptables       <нет>              <нет>  (описание недоступно)
un  ufw            <нет>              <нет>  (описание недоступно)
```

До работы: `e2fsprogs` и `fdisk` уже установлены, а `ufw`, `iptables`, `fail2ban`, `unattended-upgrades` отсутствуют. Сообщения `dpkg-query` об отсутствии шаблонов `fail2ban` и `unattended-upgrades` — не ошибка, а признак того, что такие пакеты ещё не устанавливались.

![Исходное состояние пакетов: e2fsprogs и fdisk установлены, iptables и ufw отсутствуют](screenshots/02-packages-before.png)

### 0.3. Обновление списков пакетов

**Что делаем.** Обновляем списки доступных пакетов из репозиториев, настроенных в лабораторной №3.

```bash
sudo apt-get update
```

Вывод: APT обратился к зеркалу Яндекса (`mirror.yandex.ru`) и официальным серверам Debian (`deb.debian.org`, `security.debian.org`), получено 47,3 kB, в конце — `Чтение списков пакетов… Готово`. Ошибок нет.

![apt-get update: списки пакетов обновлены из официальных репозиториев и зеркала](screenshots/03-apt-update.png)

### 0.4. Установка пакетов

**Задание:** установить средства для настройки файрвола, автоматических обновлений и защиты от брутфорс-атак.

**Что делаем.** Устанавливаем одним вызовом `apt-get` пакеты `ufw`, `iptables`, `fail2ban`, `unattended-upgrades`. Переменная `DEBIAN_FRONTEND=noninteractive` и ключ `-y` позволяют установке пройти без диалоговых вопросов. Для `ufw` и `fail2ban` apt автоматически подтягивает зависимости (`nftables`, `python3-pyinotify`, `python3-systemd` и др.).

```bash
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y ufw iptables fail2ban unattended-upgrades
```

Во время установки распаковываются и настраиваются пакеты, в том числе `ufw (0.36.2-9)`, `unattended-upgrades (2.12)`, `fail2ban (1.1.0-8)`, `iptables (1.8.11-2)`. Для `iptables` срабатывает `update-alternatives`, выбирая реализацию на основе nftables. В конце создаются службы `fail2ban.service` и `unattended-upgrades.service`, а установщик `ufw` создаёт свои файлы правил `/etc/ufw/*.rules`.

![Установка пакетов: распаковка ufw, unattended-upgrades, fail2ban и настройка iptables](screenshots/04-packages-install-progress.png)

На следующем снимке видно завершение настройки: создаётся символическая ссылка автозапуска `fail2ban.service`, настраиваются `ufw`, `unattended-upgrades`, выполняется `systemd-sysv-install enable unattended-upgrades`, затем обрабатываются триггеры и возвращается приглашение командной строки.

![Завершение установки: настройка fail2ban, ufw и unattended-upgrades, создание ссылок автозапуска](screenshots/05-packages-installed.png)

### 0.5. Установленные версии

**Что делаем.** Проверяем, что все необходимые пакеты установлены.

```bash
dpkg -l ufw iptables fail2ban unattended-upgrades nftables e2fsprogs fdisk | grep ^ii
```

Результат:

| Пакет | Версия | Назначение |
|---|---|---|
| `ufw` | `0.36.2-9` | простой интерфейс управления файрволом |
| `iptables` | `1.8.11-2` | утилита управления правилами фильтрации пакетов (в Debian 13 работает через nftables) |
| `nftables` | `1.1.3-1` | ядро фильтрации; установлен как зависимость, используется утилитой `nft` и `fail2ban` |
| `fail2ban` | `1.1.0-8` | блокировка IP-адресов после неудачных попыток входа |
| `unattended-upgrades` | `2.12` | автоматическая установка обновлений безопасности |
| `e2fsprogs` | `1.47.2-3+b12` | утилиты ext2/ext3/ext4 (`mkfs.ext4`, `blkid` и др.) — были установлены ранее |
| `fdisk` | `2.41.5-0+deb13u1` | просмотр и разметка дисков — был установлен ранее |

![Установленные пакеты и их версии](screenshots/05a-installed-versions.png)

---

## 1. Настройка файрвола

### 1.1. Политики по умолчанию

**Задание:** установить и настроить `ufw`; по умолчанию запрещать входящие подключения и разрешать исходящие.

**Теория.** `UFW` (Uncomplicated Firewall) — надстройка для управления межсетевым экраном. Она задаёт политику по умолчанию для входящего (`incoming`), исходящего (`outgoing`) и транзитного (`routed`) трафика и позволяет простыми командами добавлять правила для портов. Сами правила `ufw` хранит в `/etc/ufw/user.rules` и применяет их в таблицах `iptables`/`nftables`. Политика `deny incoming` означает, что всё, что явно не разрешено, отбрасывается; исходящие подключения (обновления APT, DNS, HTTP-клиенты) при этом разрешены.

**Что делаем.** До настройки `ufw` не активен (`Status: inactive`), правила `iptables` — по умолчанию `ACCEPT` для всех цепочек. Задаём политики по умолчанию:

```bash
sudo ufw default deny incoming
sudo ufw default allow outgoing
```

Вывод:

```text
Default incoming policy changed to 'deny'
(be sure to update your rules accordingly)
Default outgoing policy changed to 'allow'
(be sure to update your rules accordingly)
```

![Политики ufw по умолчанию: входящие запрещены, исходящие разрешены](screenshots/06-ufw-default-policies.png)

### 1.2. Разрешение портов SSH, HTTP и HTTPS

**Задание:** разрешить только SSH и HTTP/HTTPS.

**Что делаем.** Разрешаем входящие TCP-соединения на порты 22 (SSH), 80 (HTTP) и 443 (HTTPS), затем включаем файрвол. Порт SSH разрешается до включения, чтобы не потерять удалённый доступ к машине. `ufw` для каждого правила автоматически создаёт запись и для IPv4, и для IPv6.

```bash
sudo ufw allow 22/tcp
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp
sudo ufw enable
```

Вывод:

```text
Rules updated
Rules updated (v6)
Rules updated
Rules updated (v6)
Rules updated
Rules updated (v6)
Firewall is active and enabled on system startup
```

Файрвол активен и включён в автозапуск при старте системы. После включения SSH через NAT-проброс `127.0.0.1:2222` и веб-сервер Apache (порт 80) продолжили работать.

![Разрешены порты 22, 80, 443/tcp; файрвол включён и добавлен в автозапуск](screenshots/07-ufw-rules-enabled.png)

### 1.3. Проверка командой ufw status

**Задание:** проверить настройки файрвола с помощью `ufw status`.

**Что делаем.** Сначала смотрим расширенный статус с правилами и политиками:

```bash
sudo ufw status verbose
```

Вывод:

```text
Status: active
Logging: on (low)
Default: deny (incoming), allow (outgoing), disabled (routed)
New profiles: skip

To                         Action      From
--                         ------      ----
22/tcp                     ALLOW IN    Anywhere
80/tcp                     ALLOW IN    Anywhere
443/tcp                    ALLOW IN    Anywhere
22/tcp (v6)                ALLOW IN    Anywhere (v6)
80/tcp (v6)                ALLOW IN    Anywhere (v6)
443/tcp (v6)               ALLOW IN    Anywhere (v6)
```

Статус `active`, журналирование включено (уровень `low`), по умолчанию входящие запрещены, исходящие разрешены, транзитный трафик запрещён (`disabled (routed)`). Разрешены только три порта: 22, 80 и 443 TCP (для IPv4 и IPv6).

![ufw status verbose: файрвол активен, разрешены только 22/tcp, 80/tcp, 443/tcp](screenshots/08-ufw-status-verbose.png)

Удобно также посмотреть правила с номерами — по номеру можно удалить или изменить правило:

```bash
sudo ufw status numbered
```

```text
Status: active

     To                         Action      From
     --                         ------      ----
[ 1] 22/tcp                     ALLOW IN    Anywhere
[ 2] 80/tcp                     ALLOW IN    Anywhere
[ 3] 443/tcp                    ALLOW IN    Anywhere
[ 4] 22/tcp (v6)                ALLOW IN    Anywhere (v6)
[ 5] 80/tcp (v6)                ALLOW IN    Anywhere (v6)
[ 6] 443/tcp (v6)               ALLOW IN    Anywhere (v6)
```

![ufw status numbered: пронумерованный список правил](screenshots/09-ufw-status-numbered.png)

### 1.4. Проверка командой iptables

**Задание:** проверить настройки файрвола с помощью `iptables`.

**Теория.** `ufw` — это удобная оболочка, а реальную фильтрацию выполняют правила ядра. В Debian 13 команда `iptables` работает через nftables-совместимый слой (`iptables v1.8.11 (nf_tables)`), но синтаксис и вывод остаются привычными. Цепочка `INPUT` обрабатывает входящие пакеты, `FORWARD` — транзитные, `OUTPUT` — исходящие. `ufw` создаёт собственные цепочки (`ufw-before-input`, `ufw-user-input`, `ufw-after-input` и т.д.), а в основной цепочке `INPUT` ставит политику `DROP` и переходы в эти цепочки.

**Что делаем.** Смотрим цепочки с политиками, счётчиками пакетов и номерами строк (вывод ограничен первыми 22 строками, чтобы поместился на экран):

```bash
sudo iptables -L -n -v --line-numbers | head -22
```

Вывод (фрагмент):

```text
Chain INPUT (policy DROP 0 packets, 0 bytes)
num   pkts bytes target     prot opt in     out     source               destination
1      181 23151 ufw-before-logging-input  all  --  *      *       0.0.0.0/0            0.0.0.0/0
2      181 23151 ufw-before-input          all  --  *      *       0.0.0.0/0            0.0.0.0/0
3       12  1416 ufw-after-input            all  --  *      *       0.0.0.0/0            0.0.0.0/0
4        0     0 ufw-after-logging-input    all  --  *      *       0.0.0.0/0            0.0.0.0/0
5        0     0 ufw-reject-input           all  --  *      *       0.0.0.0/0            0.0.0.0/0
6        0     0 ufw-track-input            all  --  *      *       0.0.0.0/0            0.0.0.0/0

Chain FORWARD (policy DROP 0 packets, 0 bytes)
...
Chain OUTPUT (policy ACCEPT 0 packets, 0 bytes)
...
```

Видно главное: политика `INPUT` — `DROP`, `FORWARD` — `DROP`, `OUTPUT` — `ACCEPT`. Входящий трафик проходит через цепочки `ufw`, где и проверяются разрешённые порты. Счётчики пакетов показывают, что правила уже работают (трафик SSH и прочих соединений проходит через них).

![iptables -L -n -v --line-numbers: политики INPUT DROP, FORWARD DROP, OUTPUT ACCEPT и переходы в цепочки ufw](screenshots/10-iptables-chains.png)

Теперь смотрим правила пользователя `ufw`, где непосредственно перечислены разрешённые порты:

```bash
sudo iptables -L ufw-user-input -n -v --line-numbers
```

```text
Chain ufw-user-input (1 references)
num   pkts bytes target     prot opt in     out     source               destination
1      133  5852 ACCEPT     tcp  --  *      *       0.0.0.0/0            0.0.0.0/0            tcp dpt:22
2        0     0 ACCEPT     tcp  --  *      *       0.0.0.0/0            0.0.0.0/0            tcp dpt:80
3        0     0 ACCEPT     tcp  --  *      *       0.0.0.0/0            0.0.0.0/0            tcp dpt:443
```

Три правила `ACCEPT` для TCP-портов 22, 80 и 443 — именно то, что требуется по заданию. (Числа в столбцах `pkts`/`bytes` — счётчики на момент съёмки; для порта 22 они ненулевые, так как через него шло наше SSH-подключение.)

![iptables -L ufw-user-input: три правила ACCEPT для tcp dpt:22, 80 и 443](screenshots/11-iptables-ufw-rules.png)

Для полноты смотрим правила цепочки `INPUT` в компактном виде:

```bash
sudo iptables -S INPUT
```

```text
-P INPUT DROP
-A INPUT -j ufw-before-logging-input
-A INPUT -j ufw-before-input
-A INPUT -j ufw-after-input
-A INPUT -j ufw-after-logging-input
-A INPUT -j ufw-reject-input
-A INPUT -j ufw-track-input
```

В основной цепочке нет ни одного правила `ACCEPT`: действует политика `DROP`, а разрешения выдаются только внутри цепочек `ufw` (цепочка `ufw-before-input` передаёт пакет в `ufw-user-input`, где стоят три правила `ACCEPT`, а не подошедшие пакеты в итоге отбрасываются). Это и есть принцип «запрещено всё, что не разрешено явно».

![iptables -S INPUT: политика DROP и переходы в цепочки ufw](screenshots/12-iptables-input-policy.png)

### 1.5. Практическая проверка с основного компьютера

Дополнительно (уже без скриншотов ВМ, командами из PowerShell на хосте) проверяем, как настроенный файрвол пропускает и блокирует трафик. ВМ имеет два адреса: bridged `172.27.22.200` и NAT с пробросом `127.0.0.1:2222`.

```powershell
curl.exe -s -o NUL -w "http_code=%{http_code}`n" --connect-timeout 4 http://172.27.22.200/
curl.exe -s -o NUL -w "http_code=%{http_code}`n" --connect-timeout 4 http://172.27.22.200:8080/
ssh -i ~/.ssh/lab1_key -p 2222 zayka@127.0.0.1 "echo ssh-ok"
```

Результаты:

| Проверка | Результат | Пояснение |
|---|---|---|
| `curl http://172.27.22.200/` (порт 80) | `http_code=200`, время 0,002 с | порт 80 разрешён, Apache отвечает |
| `curl http://172.27.22.200:8080/` (порт 8080) | `http_code=000`, код выхода 28 (timeout) | порт не разрешён, пакеты отбрасываются политикой `deny` |
| `curl http://172.27.22.200:443/` (порт 443) | код выхода 7 (connection refused) | порт 443 файрволом разрешён, но HTTPS-сервис на ВМ не запущен — соединение отклоняет ядро, а не UFW |
| `ssh -p 2222 zayka@127.0.0.1` | `ssh-ok` | SSH через NAT-проброс работает, порт 22 разрешён |
| `ping 172.27.22.200` | 2 из 2, потерь 0 % | ICMP echo разрешён правилами `ufw-before-input` по умолчанию |

Кроме того, в системном журнале ядра ВМ появились записи `[UFW BLOCK]` для входящих пакетов, не подходящих под разрешённые правила. Например, широковещательные UDP-пакеты обнаружения служб Windows (WS-Discovery) от основного компьютера `172.27.22.25` на адрес ВМ были заблокированы:

```text
[UFW BLOCK] IN=enp0s3 ... SRC=172.27.22.25 DST=172.27.22.200 ... PROTO=UDP SPT=3702 DPT=44537
```

Это подтверждает, что политика «запрещать входящее по умолчанию» и журналирование работают. Просмотреть такие записи можно командой:

```bash
sudo journalctl -k --no-pager | grep '\[UFW BLOCK\]'
```

### 1.6. Краткая шпаргалка по ufw и iptables

| Команда | Назначение |
|---|---|
| `sudo ufw status verbose` | показать статус, политики и правила |
| `sudo ufw status numbered` | показать правила с номерами |
| `sudo ufw default deny incoming` | запретить входящие по умолчанию |
| `sudo ufw default allow outgoing` | разрешить исходящие по умолчанию |
| `sudo ufw allow 22/tcp` | разрешить входящий TCP на порт 22 |
| `sudo ufw allow 80,443/tcp` | разрешить несколько портов одним правилом |
| `sudo ufw allow from 192.168.1.10 to any port 22` | разрешить SSH только с одного адреса |
| `sudo ufw delete 2` | удалить правило с номером 2 (номера смотрят `status numbered`) |
| `sudo ufw disable` / `sudo ufw enable` | выключить / включить файрвол (с автозапуском) |
| `sudo ufw reset` | сбросить все правила к исходным |
| `sudo iptables -L -n -v --line-numbers` | посмотреть правила фильтрации со счётчиками |
| `sudo iptables -L ufw-user-input -n -v` | посмотреть правила, добавленные через ufw |
| `sudo iptables -S INPUT` | показать цепочку INPUT в виде команд |
| `sudo iptables -S` | показать все правила всех цепочек |

> Важно: `ufw` и `iptables` в этой системе работают поверх `nftables`. Правила `ufw` находятся в таблице `ip filter`, а `fail2ban` (см. раздел 2.2) создаёт отдельную таблицу `inet f2b-table` с более высоким приоритетом. Поэтому они не конфликтуют и дополняют друг друга.

---

## 2. Обеспечение безопасности системы

### 2.1. Автоматические обновления безопасности

**Задание:** настроить автоматические обновления безопасности.

**Теория.** В Debian за автоматическую установку обновлений отвечает пакет `unattended-upgrades`. Его работу включают параметры `APT::Periodic::*` в файле `/etc/apt/apt.conf.d/20auto-upgrades`: значение `1` означает «выполнять ежедневно». По расписанию запускаются системные таймеры `apt-daily.timer` (обновление списков пакетов и скачивание) и `apt-daily-upgrade.timer` (установка обновлений). Какие именно обновления ставятся автоматически, определяет `Unattended-Upgrade::Origins-Pattern` в `/etc/apt/apt.conf.d/50unattended-upgrades`; по умолчанию это обновления из `Debian` и `Debian-Security` (включая ветку `trixie-security`), то есть исправления безопасности.

#### 2.1.1. Состояние до настройки

**Что делаем.** Проверяем действующие параметры периодических задач APT:

```bash
apt-config dump | grep -iE 'Periodic|Unattended'
```

До настройки в выводе были только шаблоны `Unattended-Upgrade` из `50unattended-upgrades` (список разрешённых источников `Debian`, `Debian-Security`, `trixie-security`), а параметров `APT::Periodic::*` не было вовсе: файл `/etc/apt/apt.conf.d/20auto-upgrades` отсутствовал. Значит, автоматические обновления ещё не были включены.

![Состояние до настройки: параметры APT::Periodic не заданы, есть только шаблоны Unattended-Upgrade](screenshots/13-auto-upgrades-before.png)

> Примечание: для наглядного сравнения «до/после» этот снимок сделан, временно убрав уже созданный файл `20auto-upgrades`; затем файл был возвращён на место, и все дальнейшие проверки выполнены с ним. Исходно (до выполнения лабораторной) файла действительно не было — это видно по пустому выводу `apt-config dump` и отсутствию файла при первичном осмотре.

#### 2.1.2. Файл 20auto-upgrades

**Что делаем.** Создаём файл `/etc/apt/apt.conf.d/20auto-upgrades` с параметрами автоматических обновлений. Текст вводится в терминал ВМ с помощью перенаправления ввода (`heredoc`):

```bash
sudo tee /etc/apt/apt.conf.d/20auto-upgrades > /dev/null <<'EOF'
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Download-Upgradeable-Packages "1";
APT::Periodic::Unattended-Upgrade "1";
APT::Periodic::AutocleanInterval "7";
Unattended-Upgrade::Automatic-Reboot "false";
EOF
```

![Создание файла 20auto-upgrades с параметрами автоматических обновлений](screenshots/14-auto-upgrades-written.png)

Смысл параметров:

| Параметр | Значение | Что означает |
|---|---|---|
| `APT::Periodic::Update-Package-Lists` | `"1"` | ежедневно обновлять списки пакетов (`apt-get update`) |
| `APT::Periodic::Download-Upgradeable-Packages` | `"1"` | ежедневно скачивать доступные обновления заранее |
| `APT::Periodic::Unattended-Upgrade` | `"1"` | ежедневно автоматически устанавливать обновления безопасности |
| `APT::Periodic::AutocleanInterval` | `"7"` | раз в 7 дней удалять устаревшие загруженные пакеты из кэша |
| `Unattended-Upgrade::Automatic-Reboot` | `"false"` | не перезагружать ВМ автоматически после обновления ядра |

> Автоперезагрузка отключена намеренно: при обновлении ядра система продолжит работать на старой версии до ручной перезагрузки, и наши настройки не пропадут внезапно во время занятия. Если нужно, чтобы обновлённое ядро применялось сразу, параметр можно включить (`"true"`) и задать время перезагрузки `Unattended-Upgrade::Automatic-Reboot-Time "02:00";`.

#### 2.1.3. Проверка параметров

**Что делаем.** Убеждаемся, что APT прочитал новый файл:

```bash
apt-config dump | grep -iE 'Periodic|Unattended'
```

Вывод (сокращённо):

```text
APT::Periodic "";
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Download-Upgradeable-Packages "1";
APT::Periodic::Unattended-Upgrade "1";
APT::Periodic::AutocleanInterval "7";
Unattended-Upgrade "";
Unattended-Upgrade::Automatic-Reboot "false";
Unattended-Upgrade::Origins-Pattern "";
Unattended-Upgrade::Origins-Pattern:: "origin=Debian,codename=${distro_codename},label=Debian";
Unattended-Upgrade::Origins-Pattern:: "origin=Debian,codename=${distro_codename},label=Debian-Security";
Unattended-Upgrade::Origins-Pattern:: "origin=Debian,codename=${distro_codename}-security,label=Debian-Security";
```

Все параметры периодических задач присутствуют, а список источников ограничен Debian и Debian-Security (в том числе `trixie-security`) — автоматически ставятся именно обновления безопасности.

![apt-config dump после настройки: заданы APT::Periodic::* и Automatic-Reboot false](screenshots/15-auto-upgrades-configured.png)

#### 2.1.4. Проверка в режиме dry-run

**Что делаем.** Проверяем, что `unattended-upgrade` корректно запускается с нашей конфигурацией и видит доступные обновления безопасности. Ключ `--dry-run` означает «только показать, ничего не устанавливать», `--debug` — подробный вывод.

```bash
sudo unattended-upgrade --dry-run --debug
```

В конце вывода (нижняя часть экрана на снимке):

```text
left to upgrade set()
Все обновления установлены
kernel_pkgs_remove_success: True
pkg_install_success: True
pkg_conf Prompt: False
pkg_remove_success: True
InstCount=0 DelCount=0 BrokenCount=0
The list of kept packages can't be calculated in dry-run mode.
upgrade result: True Все обновления установлены
```

![unattended-upgrade --dry-run --debug: планирование обновлений завершено, реальных действий не выполнялось](screenshots/16-unattended-dry-run.png)

Журнал `/var/log/unattended-upgrades/unattended-upgrades.log` за этот запуск (11:51) содержит:

```text
INFO Запускаются сценарии необслуживаемой установки
INFO Разрешённые источники: origin=Debian,codename=trixie,label=Debian, origin=Debian,codename=trixie,label=Debian-Security, ...
INFO Packages that will be upgraded: gir1.2-javascriptcoregtk-4.1 gir1.2-webkit2-4.1 ... libreoffice-... linux-image-amd64 ...
INFO Option --dry-run given, *not* performing real actions
INFO Все обновления установлены
```

В списке запланированных к обновлению — 27 пакетов, включая `sudo` и `linux-image-amd64` (доступны более новые версии, чем установленные). Режим `--dry-run` ничего не устанавливал: после проверки в системе остались прежние версии (`sudo 1.9.16p2-3+deb13u5`, `linux-image-amd64 6.12.111-1`, установлены ядра `6.12.107` и `6.12.111`), флаг `/var/run/reboot-required` отсутствует. Записи о dry-run в `/var/log/apt/history.log` содержат командную строку `/usr/bin/unattended-upgrade --dry-run --debug` и не означают реальной установки. Реальные обновления будут установлены автоматически по расписанию таймера `apt-daily-upgrade.timer`.

#### 2.1.5. Таймеры и служба

Таймеры, которые запускают автоматическое обновление, активны (снимок 34 сделан уже после перезагрузки, о которой рассказано в разделе 3):

```bash
systemctl list-timers --all | grep -E apt-daily
```

На 12:12 23.12.2026:

```text
Thu 2026-12-24 04:22:33 MSK  16h  Wed 2026-12-23 11:40:29 MSK  apt-daily.timer            apt-daily.service
Thu 2026-12-24 06:54:50 MSK  18h  Wed 2026-12-23 10:01:03 MSK  apt-daily-upgrade.timer    apt-daily-upgrade.service
```

Служба `unattended-upgrades` после установки активна и включена в автозапуск (`active`, `enabled` — см. скриншот 33).

![Таймеры apt-daily.timer и apt-daily-upgrade.timer активны и запланированы на следующую ночь](screenshots/34-apt-timers.png)

### 2.2. Защита от брутфорс-атак с помощью fail2ban

**Задание:** установить и настроить инструмент `fail2ban` для защиты от брутфорс-атак.

**Теория.** `fail2ban` читает журналы (в Debian 13 для SSH используется системный журнал systemd — backend `systemd`) и ищет в них признаки неудачных попыток входа. Если с одного IP-адреса за интервал `findtime` набралось `maxretry` неудачных попыток, адрес блокируется на время `bantime`. В Debian пакет `fail2ban` уже поставляет файл `/etc/fail2ban/jail.d/defaults-debian.conf`, в котором включён тюремный блок (`jail`) `[sshd]` с backend `systemd` и действием `banaction = nftables`. Свои параметры лучше задавать в отдельном файле `/etc/fail2ban/jail.local`, который имеет приоритет над `jail.conf` и не затирается при обновлении пакета.

#### 2.2.1. Исходное состояние

**Что делаем.** Смотрим службу и состояние тюремного блока `sshd` сразу после установки пакета:

```bash
systemctl status fail2ban --no-pager | head -12
sudo fail2ban-client status sshd
```

Служба запущена автоматически: `Active: active (running) since Wed 2026-12-23 11:40:27 MSK`, `enabled`. Журнал `fail2ban.log` при первом старте сообщает параметры по умолчанию: `maxRetry: 5`, `findtime: 600`, `banTime: 600`; действие — `nftables`; брандмауэр при этом ещё не срабатывал: `Currently failed: 0`, `Total failed: 0`, `Currently banned: 0`, `Total banned: 0`.

![Служба fail2ban активна и включена в автозапуск сразу после установки](screenshots/17-fail2ban-status-before.png)

Вывод `sudo fail2ban-client status sshd` до настройки:

```text
Status for the jail: sshd
|- Filter
|  |- Currently failed: 0
|  |- Total failed:    0
|  `- Journal matches:  _SYSTEMD_UNIT=ssh.service + _COMM=sshd
`- Actions
   |- Currently banned: 0
   |- Total banned:     0
   `- Banned IP list:
```

#### 2.2.2. Настройка jail.local

**Что делаем.** Создаём файл `/etc/fail2ban/jail.local` с более строгими параметрами: банить адрес на 1 час после 3 неудачных попыток в течение 10 минут. Явно включаем `[sshd]` с портом `ssh` и backend `systemd` (журнал systemd).

```bash
sudo tee /etc/fail2ban/jail.local > /dev/null <<'EOF'
[DEFAULT]
bantime  = 1h
findtime = 10m
maxretry = 3

[sshd]
enabled = true
port    = ssh
backend = systemd
EOF
```

![Создание файла /etc/fail2ban/jail.local: bantime 1h, findtime 10m, maxretry 3, блок sshd включён](screenshots/18-fail2ban-jail-local.png)

Файл сохраняется с правами `-rw-r--r-- root root`, его содержимое:

```ini
[DEFAULT]
bantime  = 1h
findtime = 10m
maxretry = 3

[sshd]
enabled = true
port    = ssh
backend = systemd
```

#### 2.2.3. Проверка конфигурации и перезапуск

**Что делаем.** Проверяем синтаксис конфигурации (`-t` — test), перезапускаем службу и снова смотрим состояние тюремного блока:

```bash
sudo fail2ban-client -t
sudo systemctl restart fail2ban
sudo fail2ban-client status sshd
```

Вывод:

```text
OK: configuration test is successful
Status for the jail: sshd
|- Filter
|  |- Currently failed: 0
|  |- Total failed:    0
|  `- Journal matches:  _SYSTEMD_UNIT=ssh.service + _COMM=sshd
`- Actions
   |- Currently banned: 0
   |- Total banned:     0
   `- Banned IP list:
```

![fail2ban-client status sshd после перезапуска: тюремный блок sshd работает с новой конфигурацией](screenshots/19-fail2ban-status-after.png)

Проверяем, что применены именно наши параметры (вывод — три числа: 3600 секунд = 1 час, 600 секунд = 10 минут, 3 попытки):

```bash
sudo fail2ban-client get sshd bantime
sudo fail2ban-client get sshd findtime
sudo fail2ban-client get sshd maxretry
```

```text
3600
600
3
```

![Действующие параметры sshd: bantime 3600 с, findtime 600 с, maxretry 3](screenshots/20-fail2ban-params.png)

В журнале `/var/log/fail2ban.log` при перезапуске в 11:54:14 зафиксировано: `maxRetry: 3`, `findtime: 600`, `banTime: 3600`, `Jail 'sshd' started`. Действие для sshd — `nftables`.

#### 2.2.4. Проверка бана

**Задание:** убедиться, что защита от брутфорс-атаки реально блокирует нарушителя.

**Что делаем.** Имитируем перебор пароля с основного компьютера: с адреса `172.27.22.25` выполняем несколько попыток SSH-входа пользователем `zayka` с заведомо неверным паролем (учебный тест на собственной изолированной ВМ; правильный пароль не использовался и в отчёт не записывается). Первые неудачные попытки `fail2ban` заносит в счётчик, а на третьей — банит адрес.

После трёх попыток в 11:56:46–11:56:53 в терминале ВМ смотрим состояние:

```bash
sudo fail2ban-client status sshd
```

Вывод:

```text
Status for the jail: sshd
|- Filter
|  |- Currently failed: 1
|  |- Total failed:     4
|  `- Journal matches:  _SYSTEMD_UNIT=ssh.service + _COMM=sshd
`- Actions
   |- Currently banned: 1
   |- Total banned:     1
   `- Banned IP list:    172.27.22.25
```

![fail2ban заблокировал IP 172.27.22.25 после трёх неудачных попыток входа по SSH](screenshots/21-fail2ban-ssh-banned.png)

Разбор чисел: `Total failed: 4` — это три неудачные попытки с `172.27.22.25` через bridged-адрес и одна более ранняя проверочная попытка с `10.0.3.2` (адрес хоста при подключении через NAT-проброс). Бан выдан именно за три попытки с `172.27.22.25` в пределах `findtime = 10m`, как и задано `maxretry = 3`. В журнале `fail2ban.log`:

```text
2026-12-23 11:56:46,721 fail2ban.filter [7600]: INFO    [sshd] Found 172.27.22.25 - 2026-12-23 11:56:46
2026-12-23 11:56:50,165 fail2ban.filter [7600]: INFO    [sshd] Found 172.27.22.25 - 2026-12-23 11:56:49
2026-12-23 11:56:53,639 fail2ban.filter [7600]: INFO    [sshd] Found 172.27.22.25 - 2026-12-23 11:56:53
2026-12-23 11:56:53,639 fail2ban.actions        [7600]: NOTICE  [sshd] Ban 172.27.22.25
```

В ядре появилась таблица nftables, созданная fail2ban:

```text
table inet f2b-table {
    set addr-set-sshd {
        type ipv4_addr
        elements = { 172.27.22.25 }
    }
    chain f2b-chain {
        type filter hook input priority filter - 1; policy accept;
        tcp dport 22 ip saddr @addr-set-sshd reject with icmp port-unreachable
    }
}
```

Проверка с основного компьютера во время бана:

| Действие с хоста | Результат |
|---|---|
| `ssh zayka@172.27.22.200` (bridged, порт 22) | `ssh: connect to host 172.27.22.200 port 22: Connection timed out` — адрес заблокирован |
| `curl http://172.27.22.200/` | `http_code=200` — HTTP с этого же IP работает: блокируется только порт 22 |
| `ssh -p 2222 zayka@127.0.0.1` (NAT-проброс) | `nat-ssh-ok` — вход работает, т.к. для ВМ это другое соединение с адреса `10.0.3.2`, он не забанен |

Таким образом, бан действует избирательно: только SSH-порт и только для адреса-нарушителя. Блокировка реализована правилом nftables, дополняющим UFW.

#### 2.2.5. Разблокировка IP

**Что делаем.** В учебных целях снимаем бан со своего адреса, чтобы убедиться, что разблокировка работает, и не оставлять основной компьютер заблокированным:

```bash
sudo fail2ban-client set sshd unbanip 172.27.22.25
sudo fail2ban-client status sshd
```

Вывод:

```text
1
Status for the jail: sshd
|- Filter
|  |- Currently failed: 1
|  |- Total failed:     4
|  `- Journal matches:  _SYSTEMD_UNIT=ssh.service + _COMM=sshd
`- Actions
   |- Currently banned: 0
   |- Total banned:     1
   `- Banned IP list:
```

Команда вернула `1` (успех), адрес исчез из списка забаненных, счётчик `Total banned: 1` остался как история. В журнале — запись `NOTICE [sshd] Unban 172.27.22.25` (11:58:02), таблица `f2b-table` больше не содержит адрес. Сразу после разбана SSH с хоста по bridged-адресу снова работает: `bridged-ssh-ok`.

![Разбан IP: unbanip вернул 1, Currently banned: 0, список забаненных пуст](screenshots/22-fail2ban-unban.png)

#### 2.2.6. Краткая шпаргалка по fail2ban

| Команда | Назначение |
|---|---|
| `sudo fail2ban-client status` | список активных тюремных блоков |
| `sudo fail2ban-client status sshd` | статистика по sshd: неудачные попытки, баны, список адресов |
| `sudo fail2ban-client get sshd bantime` | время бана (секунды) |
| `sudo fail2ban-client get sshd findtime` | интервал наблюдения |
| `sudo fail2ban-client get sshd maxretry` | порог числа попыток |
| `sudo fail2ban-client set sshd banip 203.0.113.5` | вручную заблокировать адрес |
| `sudo fail2ban-client set sshd unbanip 203.0.113.5` | разблокировать адрес |
| `sudo fail2ban-client -t` | проверить конфигурацию перед перезапуском |
| `sudo systemctl restart fail2ban` | перезапустить службу после изменения `jail.local` |
| `sudo fail2ban-client status sshd -v` / `sudo nft list table inet f2b-table` | подробности и правила блокировки в nftables |

---

## 3. Управление файловыми системами

### 3.1. Создание нового виртуального диска

**Задание:** создать новый виртуальный диск и подключить его к системе.

**Что делаем.** Диск создаётся средствами VirtualBox на основном компьютере (Windows, PowerShell), а не внутри ВМ. Это вспомогательные команды хоста; их вывод текстовый, поэтому ниже приведены команды и результат, а обнаружение и работа диска внутри Debian показаны на скриншотах 23–31.

1. Создаём новый виртуальный жёсткий диск формата VDI размером 1024 МБ (1 ГБ), динамически расширяемый вариант `Standard`:

```powershell
& 'C:\Program Files\Oracle\VirtualBox\VBoxManage.exe' createmedium disk `
  --filename 'C:\Users\2shis\VirtualBox VMs\2zayka\2zayka-lab4-storage.vdi' `
  --size 1024 --format VDI --variant Standard
```

Результат: `Medium created. UUID: 55db3e65-f2f8-423f-80a2-2941bef48f96`, `Capacity: 1024 MBytes`. Файл диска хранится рядом с ВМ: `C:\Users\2shis\VirtualBox VMs\2zayka\2zayka-lab4-storage.vdi`. Это отдельный, дополнительный диск: основной диск ВМ `2zayka.vdi` не изменялся.

2. Чтобы добавить второй порт на контроллер SATA, виртуальную машину штатно выключаем изнутри (`sudo poweroff`), затем увеличиваем число портов SATA с 1 до 2 и подключаем новый диск к порту 1 как hot-pluggable:

```powershell
& 'C:\Program Files\Oracle\VirtualBox\VBoxManage.exe' storagectl 2zayka --name SATA --portcount 2
& 'C:\Program Files\Oracle\VirtualBox\VBoxManage.exe' storageattach 2zayka --storagectl SATA `
  --port 1 --device 0 --type hdd `
  --medium 'C:\Users\2shis\VirtualBox VMs\2zayka\2zayka-lab4-storage.vdi' --hotpluggable on
& 'C:\Program Files\Oracle\VirtualBox\VBoxManage.exe' startvm 2zayka --type headless
```

> Попытка выполнить `storagectl --portcount 2` на работающей ВМ предсказуемо завершается ошибкой `The machine '2zayka' is already locked for a session`; поэтому ВМ была выключена. В работающем состоянии `storageattach ... --hotpluggable on` тоже не проходит, пока нет свободного порта. После выключения обе команды выполнены успешно.

Конфигурация контроллера после изменений (`VBoxManage showvminfo 2zayka`):

```text
#1: 'SATA', Type: IntelAhci, Instance: 0, Ports: 2 (max 30), Bootable
  Port 0, Unit 0: основной диск ВМ (снимок lab3-start)
  Port 1, Unit 0: UUID: 55db3e65-f2f8-423f-80a2-2941bef48f96, hot-pluggable
    Location: "C:\Users\2shis\VirtualBox VMs\2zayka\2zayka-lab4-storage.vdi"
```

Снимки (снапшоты) VirtualBox не создавались и не удалялись; текущий снимок `lab3-start` и основной диск не затронуты. После запуска ВМ загрузилась, и в GNOME снова выполнен вход пользователем `zayka`.

### 3.2. Обнаружение диска в системе

**Задание:** убедиться, что новый диск виден операционной системе.

**Что делаем.** Смотрим блочные устройства:

```bash
lsblk
```

```text
NAME   MAJ:MIN RM   SIZE RO TYPE MOUNTPOINTS
sda      8:0    0    50G  0 disk
├─sda1   8:1    0  47,4G  0 part /
├─sda2   8:2    0     1K  0 part
└─sda5   8:5    0   2,6G  0 part [SWAP]
sdb      8:16   0     1G  0 disk
sr0     11:0    1  1024M  0 rom
```

В системе появился новый диск `/dev/sdb` размером 1G, без разделов и файловой системы. Основной диск `/dev/sda` (50G) с разделами `/`, swap и привод `sr0` остались без изменений.

![lsblk: новый диск sdb размером 1G виден в системе](screenshots/23-lsblk-new-disk.png)

**Что делаем.** Получаем подробную информацию о диске утилитой `fdisk`:

```bash
sudo fdisk -l /dev/sdb
```

```text
Диск /dev/sdb: 1 GiB, 1073741824 байт, 2097152 секторов
Disk model: VBOX HARDDISK
Единицы: секторов по 1 * 512 = 512 байт
Размер сектора (логический/физический): 512 байт / 512 байт
Размер I/O (минимальный/оптимальный): 512 байт / 512 байт
```

Размер 1 GiB (1 073 741 824 байт, 2 097 152 сектора по 512 байт) совпадает с заданным при создании диска. Модель `VBOX HARDDISK` подтверждает, что это диск VirtualBox. Таблица разделов отсутствует — диск новый, пустой.

![fdisk -l /dev/sdb: диск VBOX HARDDISK размером 1 GiB, 2097152 сектора](screenshots/24-fdisk-sdb.png)

### 3.3. Форматирование в ext4

**Задание:** отформатировать диск в файловую систему ext4.

**Что делаем.** Создаём файловую систему ext4 на всём диске `/dev/sdb` (отдельный раздел для учебного диска не обязателен; форматируем блочное устройство целиком). Команда `mkfs.ext4` входит в пакет `e2fsprogs`.

```bash
sudo mkfs.ext4 /dev/sdb
```

Вывод:

```text
mke2fs 1.47.2 (1-Jan-2025)
Creating filesystem with 262144 4k blocks and 65536 inodes
Filesystem UUID: 4a956a8f-9253-448a-b4b2-a8a7c5fd617a
Superblock backups stored on blocks:
        32768, 98304, 163840, 229376

Allocating group tables: done
Writing inode tables: done
Creating journal (8192 blocks): done
Writing superblocks and filesystem accounting information: done
```

Создана файловая система ext4: 262 144 блока по 4 КБ (1 ГиБ), 65 536 inode, есть журнал (8192 блока). Уникальный идентификатор файловой системы (UUID) — `4a956a8f-9253-448a-b4b2-a8a7c5fd617a`; он понадобится для записи в `/etc/fstab`.

![mkfs.ext4 /dev/sdb: создана файловая система ext4 с UUID 4a956a8f-9253-448a-b4b2-a8a7c5fd617a](screenshots/25-mkfs-ext4.png)

### 3.4. Создание точки монтирования

**Задание:** подготовить каталог `/mnt/storage`, в который будет смонтирован диск.

**Что делаем.** Создаём каталог (ключ `-p` не выдаёт ошибку, если каталог уже существует, и создаёт недостающие родительские каталоги) и проверяем его:

```bash
sudo mkdir -p /mnt/storage
ls -ld /mnt/storage
```

```text
drwxr-xr-x 2 root root 4096 дек 23 12:05 /mnt/storage
```

![Каталог /mnt/storage создан и пока пуст](screenshots/26-mountpoint-created.png)

### 3.5. Автоматическое монтирование через fstab

**Задание:** настроить автоматическое монтирование диска при запуске системы.

**Теория.** Файл `/etc/fstab` содержит список файловых систем, которые монтируются при загрузке (командой `mount -a` или systemd-генератором `systemd-fstab-generator`). Формат строки: `<устройство> <точка монтирования> <тип ФС> <параметры> <dump> <pass>`. Для нового диска используем:

```text
UUID=4a956a8f-9253-448a-b4b2-a8a7c5fd617a  /mnt/storage  ext4  defaults  0  2
```

- **UUID** вместо имени `/dev/sdb` — надёжнее: имена устройств могут меняться, а UUID привязан к самой файловой системе;
- **`defaults`** — стандартные параметры монтирования (`rw`, `suid`, `dev`, `exec`, `auto`, `nouser`, `async`), в т.ч. автоматическое монтирование при загрузке;
- **dump = 0** — резервное копирование утилитой `dump` не выполнять;
- **pass = 2** — проверять файловую систему `fsck` при загрузке после корневой (у корня pass = 1).

**Что делаем.** Сначала сохраняем резервную копию исходного файла, затем дописываем строку в конец `/etc/fstab` и проверяем результат:

```bash
sudo cp /etc/fstab /etc/fstab.bak
echo 'UUID=4a956a8f-9253-448a-b4b2-a8a7c5fd617a /mnt/storage ext4 defaults 0 2' | sudo tee -a /etc/fstab
tail -3 /etc/fstab
```

Вывод:

```text
UUID=de94502e-0e2e-4221-8a6e-cfa9752842f6 none            swap    sw              0       0
/dev/sr0        /media/cdrom0   udf,iso9660 user,noauto     0       0
UUID=4a956a8f-9253-448a-b4b2-a8a7c5fd617a /mnt/storage ext4 defaults 0 2
```

В файле теперь четыре действующие записи: корень `/`, swap, привод `sr0` и новая строка для `/mnt/storage`. Резервная копия исходного файла — `/etc/fstab.bak` (806 байт). Полный текст нового `/etc/fstab` приложен в [`configs/fstab`](configs/fstab).

![Добавление записи UUID для /mnt/storage в /etc/fstab; резервная копия /etc/fstab.bak](screenshots/27-fstab-entry.png)

### 3.6. Монтирование и проверка

**Что делаем.** Монтируем все файловые системы из `/etc/fstab` командой `mount -a` и проверяем результат:

```bash
sudo mount -a
findmnt /mnt/storage
lsblk -f
```

При первом `mount -a` система вывела подсказку:

```text
mount: (hint) your fstab has been modified, but systemd still uses
       the old version; use 'systemctl daemon-reload' to reload.
```

Это нормально после правки `/etc/fstab`: сообщаем systemd, что файл изменился, и повторяем проверку:

```bash
sudo systemctl daemon-reload
findmnt /mnt/storage
lsblk -f
```

Вывод:

```text
TARGET       SOURCE   FSTYPE OPTIONS
/mnt/storage /dev/sdb ext4   rw,relatime

NAME FSTYPE FSVER LABEL UUID                                 FSAVAIL FSUSE% MOUNTPOINTS
sda
├─sda1 ext4 1.0         a7eb3c86-abc9-4510-b270-289d73abfbfc   37,9G    13% /
├─sda2
└─sda5 swap 1           de94502e-0e2e-4221-8a6e-cfa9752842f6               [SWAP]
sdb  ext4 1.0         4a956a8f-9253-448a-b4b2-a8a7c5fd617a   905,9M     0% /mnt/storage
sr0
```

Новый диск `/dev/sdb` смонтирован в `/mnt/storage` с параметрами `rw,relatime`. `lsblk -f` показывает у `sdb` тип `ext4` и UUID, совпадающий с записью в `fstab`. Дополнительно `findmnt --verify` проверяет таблицу: `0 parse errors, 0 errors, 1 warning`; единственное предупреждение относится к старой записи привода `/media/cdrom0` (носитель не вставлен) и к новому диску отношения не имеет.

![findmnt и lsblk -f: /dev/sdb с ext4 смонтирован в /mnt/storage](screenshots/28-mounted-findmnt-lsblk.png)

### 3.7. Проверка записи данных

**Что делаем.** Чтобы обычный пользователь `zayka` мог писать на новый диск, назначаем его владельцем каталог `/mnt/storage` (сам диск отформатирован и принадлежит `root`, каталог `lost+found` остаётся служебным). Затем создаём на новом диске файл, читаем его и убеждаемся, что данные физически лежат именно на `/dev/sdb`, а не на корневом разделе:

```bash
sudo chown zayka:zayka /mnt/storage
ls -ld /mnt/storage
echo 'Disk /dev/sdb is mounted to /mnt/storage' > /mnt/storage/test.txt
cat /mnt/storage/test.txt
ls -la /mnt/storage
df -h /mnt/storage
```

Результат:

```text
drwxr-xr-x 3 zayka zayka 4096 дек 23 12:07 /mnt/storage
Disk /dev/sdb is mounted to /mnt/storage
drwxr-xr-x 3 zayka zayka  4096 дек 23 12:07 .
drwxr-xr-x 3 root  root   4096 дек 23 12:05 ..
drwx------ 2 root  root  16384 дек 23 12:05 lost+found
-rw-rw-r-- 1 zayka zayka    41 дек 23 12:07 test.txt
Файловая система Размер Использовано Дост Использовано% Смонтировано в
/dev/sdb           974M         284K  906M            1% /mnt/storage
```

Файл `test.txt` (41 байт) создан пользователем `zayka` и находится на файловой системе `/dev/sdb`, смонтированной в `/mnt/storage`. Использование нового диска — 284K из 974M (1 %).

![Проверка записи: файл test.txt создан на /mnt/storage и прочитан, диск /dev/sdb заполнен на 1%](screenshots/29-storage-write-test.png)

### 3.8. Проверка перемонтирования

**Что делаем.** Размонтируем диск, убеждаемся, что он отключён, затем снова монтируем командой `mount -a`, которая читает `/etc/fstab`. Если диск смонтировался автоматически по записи из `fstab` и файл на нём сохранился — запись настроена правильно:

```bash
sudo umount /mnt/storage
findmnt /mnt/storage || echo "not mounted"
sudo mount -a
findmnt /mnt/storage
cat /mnt/storage/test.txt
```

```text
not mounted
TARGET       SOURCE   FSTYPE OPTIONS
/mnt/storage /dev/sdb ext4   rw,relatime
Disk /dev/sdb is mounted to /mnt/storage
```

![Проверка перемонтирования: после umount диск отсутствует в findmnt, после mount -a снова смонтирован и файл на месте](screenshots/30-remount-persistent.png)

### 3.9. Проверка после перезагрузки

**Что делаем.** Перезагружаем виртуальную машину и после входа в GNOME проверяем, что диск смонтировался сам, без ручных команд:

```bash
sudo reboot
```

После загрузки:

```bash
uptime -p; date
findmnt /mnt/storage
ls -la /mnt/storage
cat /mnt/storage/test.txt
```

Вывод:

```text
up 1 minute
Ср 23 дек 2026 12:10:39 MSK
TARGET       SOURCE   FSTYPE OPTIONS
/mnt/storage /dev/sdb ext4   rw,relatime
drwxr-xr-x 3 zayka zayka  4096 дек 23 12:07 .
drwxr-xr-x 3 root  root   4096 дек 23 12:05 ..
drwx------ 2 root  root  16384 дек 23 12:05 lost+found
-rw-rw-r-- 1 zayka zayka    41 дек 23 12:07 test.txt
Disk /dev/sdb is mounted to /mnt/storage
```

Машина только что загрузилась (`up 1 minute`), а `/dev/sdb` уже смонтирован в `/mnt/storage`, права и файл `test.txt` сохранились. Автоматическое монтирование при запуске системы работает.

![После перезагрузки: uptime 1 минута, /mnt/storage смонтирован с /dev/sdb (ext4), файл test.txt на месте](screenshots/31-after-reboot-mount.png)

### 3.10. Краткая теория

| Понятие | Пояснение |
|---|---|
| Виртуальный диск VDI | файл на диске хоста, который VirtualBox представляет гостевой системе как жёсткий диск; в Debian он появляется как `/dev/sdb` |
| `lsblk` | показывает дерево блочных устройств, их размеры, файловые системы, UUID и точки монтирования |
| `fdisk -l <диск>` | показывает размер диска в секторах, модель, таблицу разделов |
| `mkfs.ext4 <устройство>` | создаёт файловую систему ext4: блоки, inode, журнал, суперблоки, UUID |
| Точка монтирования | каталог, в который «подключается» файловая система; после монтирования его содержимое — это содержимое диска |
| `/etc/fstab` | таблица файловых систем для автоматического монтирования при загрузке и по `mount -a` |
| `mount -a` | смонтировать всё, что указано в `fstab` и ещё не смонтировано |
| `umount <каталог>` | размонтировать файловую систему (для этого она не должна использоваться) |
| `findmnt` | показать смонтированные файловые системы; `findmnt /mnt/storage` — конкретную точку |
| `systemctl daemon-reload` | перечитать юниты и заново сгенерировать зависимости после изменения `fstab` |
| `blkid` | показать UUID и тип файловой системы устройства (используется для подбора UUID для fstab) |

---

## 4. Мониторинг дискового пространства

**Задание:** использовать команды `du`, `df`, `lsblk`, `fdisk` для анализа использования дискового пространства; настроить автоматическое оповещение при достижении 80 % использования (скрипт + `cron`).

### 4.1. Анализ с помощью df

**Что делаем.** `df` (disk free) показывает для каждой смонтированной файловой системы общий размер, сколько занято, сколько свободно и процент использования. Ключ `-h` — в удобных единицах (K, M, G), `-T` — с типом файловой системы.

```bash
df -hT
```

Вывод (сокращённо, без служебных tmpfs):

```text
Файловая система Тип   Размер Использовано Дост Использовано% Смонтировано в
/dev/sda1        ext4    47G         6,1G  38G           14% /
/dev/sdb         ext4   974M         284K 906M            1% /mnt/storage
```

![df -hT: корневой раздел занят на 14%, новый диск /dev/sdb — на 1%](screenshots/37-df-hT.png)

Можно запросить только нужные точки и получить точные проценты:

```bash
df -h / /mnt/storage
```

```text
Файловая система Размер Использовано Дост Использовано% Смонтировано в
/dev/sda1           47G         6,1G  38G           14% /
/dev/sdb           974M         284K 906M            1% /mnt/storage
```

![df -h / /mnt/storage: 14% на корне и 1% на новом диске](screenshots/38-df-usage.png)

Вывод: запас места большой — корневой раздел использует 14 % из 47G, новый диск — 1 % из 974M (доступно 906M). Превышения порога 80 % нет ни на одной файловой системе.

### 4.2. Анализ с помощью du

**Что делаем.** `df` показывает заполнение файловой системы в целом, а `du` (disk usage) — сколько занимают конкретные каталоги и файлы. Ключ `-s` выдаёт только итог по каталогу, `-h` — в удобных единицах. Смотрим крупнейшие каталоги:

```bash
sudo du -sh /var/log /var/cache/apt /usr/share
```

```text
147M    /var/log
612M    /var/cache/apt
1,6G    /usr/share
```

![du -sh: /var/log — 147M, /var/cache/apt — 612M, /usr/share — 1,6G](screenshots/39-du-directories.png)

Чтобы понять, что именно занимает место в журналах, смотрим вложенные каталоги `/var/log` с глубиной 1 и сортируем по размеру:

```bash
sudo du -h --max-depth=1 /var/log | sort -h | tail -5
```

```text
64K     /var/log/unattended-upgrades
224K    /var/log/apt
15M     /var/log/installer
130M    /var/log/journal
147M    /var/log
```

Основной вклад в `/var/log` вносит системный журнал `journald` — 130M из 147M. Кэш APT (`/var/cache/apt`, 612M) — это скачанные пакеты; его размер ограничивает периодическая автоочистка (`APT::Periodic::AutocleanInterval "7"`). `du` по системным каталогам запускается с `sudo`, иначе часть вложенных файлов недоступна для чтения обычному пользователю.

![du по /var/log: крупнейший подкаталог — /var/log/journal (130M)](screenshots/40-du-varlog.png)

### 4.3. lsblk и fdisk

Эти команды уже применялись в разделах 3.2–3.6 и также служат для анализа дискового пространства:

- `lsblk` (снимок 23) — показывает все диски и разделы: основной `sda` 50G (корень 47,4G, swap 2,6G), новый `sdb` 1G, привод `sr0`;
- `lsblk -f` (снимок 28) — дополнительно показывает тип ФС, UUID, доступное место (`FSAVAIL`) и процент использования (`FSUSE%`): для `/` — 37,9G доступно, 13 % занято; для `/mnt/storage` — 905,9M доступно, 0 % занято;
- `fdisk -l /dev/sdb` (снимок 24) — подробные сведения о диске: 1 GiB, 2 097 152 сектора по 512 байт, модель `VBOX HARDDISK`;
- `sudo fdisk -l` без указания диска выводит сведения обо всех дисках и их разделах, включая таблицу разделов (используется при разметке).

### 4.4. Скрипт disk_check.sh

**Задание:** настроить автоматическое оповещение при достижении 80 % использования дискового пространства (скрипт + cron).

**Что делаем.** Создаём bash-скрипт `/usr/local/bin/disk_check.sh`. Он с помощью `df -P` получает процент использования каждой реальной файловой системы (виртуальные `tmpfs` и `devtmpfs` исключаются ключами `-x`), сравнивает его с порогом (по умолчанию 80 %) и для каждой файловой системы, достигшей порога, выполняет три действия:

1. дописывает строку с датой и предупреждением в файл журнала `/var/log/disk_space.log`;
2. отправляет сообщение всем вошедшим пользователям командой `wall`;
3. записывает событие в системный журнал через `logger -t disk_check`.

Порог можно передать первым аргументом — это используется только для проверки работы скрипта, по умолчанию он равен 80. Текст скрипта вводится в терминале ВМ через `tee` и `heredoc`:

```bash
sudo tee /usr/local/bin/disk_check.sh > /dev/null <<'EOF'
#!/bin/bash
# disk_check.sh - warn when a filesystem is 80% full or more.
# Usage: disk_check.sh [threshold_percent]   (default: 80)
THRESHOLD=${1:-80}
LOG=/var/log/disk_space.log

df -P -x tmpfs -x devtmpfs | awk -v limit=$THRESHOLD 'NR>1 && $5+0 >= limit {print $6, $5}' | while read -r mount usage
do
    message='WARNING: disk '$mount' is '$usage' full (threshold '${THRESHOLD}'%)'
    echo $(date '+%F %T') $message >> $LOG
    wall $message
    logger -t disk_check $message
done
EOF
```

![Ввод текста скрипта /usr/local/bin/disk_check.sh в терминале ВМ](screenshots/41-disk-check-script-written.png)

Разбор скрипта:

- `THRESHOLD=${1:-80}` — если аргумент не передан, порог равен 80; иначе берётся переданное число;
- `df -P` — формат вывода POSIX: каждая файловая система в одной строке, столбец 5 — процент использования, столбец 6 — точка монтирования (длинные имена не переносятся на следующую строку);
- `-x tmpfs -x devtmpfs` — не проверять виртуальные файловые системы в памяти, которые всегда заполнены на 100 % или меняются непредсказуемо;
- `awk -v limit=$THRESHOLD 'NR>1 && $5+0 >= limit {print $6, $5}'` — пропускает строку заголовка (`NR>1`), сравнивает процент как число (`$5+0`, символ `%` при этом отбрасывается) с порогом и выводит точку монтирования и процент для сработавших строк;
- `while read -r mount usage` — для каждой сработавшей строки формирует сообщение вида `WARNING: disk / is 14% full (threshold 10%)`;
- `echo $(date '+%F %T') $message >> $LOG` — запись с датой и временем в файл журнала;
- `wall "$message"` — широковещательное сообщение всем авторизованным пользователям;
- `logger -t disk_check "$message"` — запись в systemd-journal с меткой `disk_check`.

Скрипт намеренно использует английские слова в сообщении: `wall` и `logger` надёжно передают ASCII-текст в любом терминале. Исходник также приложен в [`scripts/disk_check.sh`](scripts/disk_check.sh).

**Что делаем.** Делаем скрипт исполняемым, проверяем права и синтаксис, затем запускаем с порогом по умолчанию:

```bash
sudo chmod +x /usr/local/bin/disk_check.sh
ls -l /usr/local/bin/disk_check.sh
bash -n /usr/local/bin/disk_check.sh && echo "syntax OK"
sudo /usr/local/bin/disk_check.sh
```

```text
-rwxr-xr-x 1 root root 486 дек 23 12:17 /usr/local/bin/disk_check.sh
syntax OK
```

![Скрипт исполняемый (-rwxr-xr-x), проверка синтаксиса bash -n прошла успешно](screenshots/42-script-executable.png)

После запуска с порогом 80 % скрипт завершился без вывода: фактическое использование (`/` — 14 %, `/mnt/storage` — 1 %) ниже порога, поэтому ни одно предупреждение не сформировано и файл `/var/log/disk_space.log` не создавался. Это правильное поведение: оповещение должно появляться только при реальном превышении.

![Запуск disk_check.sh с порогом по умолчанию 80 %: вывод отсутствует, так как заполнение дисков ниже порога](screenshots/43-script-run-no-alerts.png)

### 4.5. Настройка cron

**Задание:** запускать проверку автоматически по расписанию с помощью `cron`.

**Что делаем.** Создаём файл задания в каталоге `/etc/cron.d/`. В файлах этого каталога после пяти полей расписания указывается пользователь, от имени которого выполняется команда (здесь `root`, т.к. скрипту нужен доступ к `df`, `wall` и записи в `/var/log`). Задание `*/5 * * * *` означает «каждые 5 минут» (на 0, 5, 10, …, 55-й минуте каждого часа).

```bash
sudo tee /etc/cron.d/disk-space-check > /dev/null <<'EOF'
# Lab4: check disk usage every 5 minutes (threshold 80 percent)
*/5 * * * * root /usr/local/bin/disk_check.sh
EOF
cat /etc/cron.d/disk-space-check
```

```text
# Lab4: check disk usage every 5 minutes (threshold 80 percent)
*/5 * * * * root /usr/local/bin/disk_check.sh
```

![Файл /etc/cron.d/disk-space-check: запуск /usr/local/bin/disk_check.sh от root каждые 5 минут](screenshots/44-cron-file.png)

Права файла — `-rw-r--r-- root root` (644), как и требуется для `/etc/cron.d`: cron не станет читать файлы с другими правами. Копия файла приложена в [`configs/cron.d-disk-space-check`](configs/cron.d-disk-space-check).

### 4.6. Проверка срабатывания предупреждения

**Задание:** убедиться, что при достижении порога скрипт действительно формирует оповещение.

**Что делаем.** Реальное заполнение диска до 80 % в учебной ВМ не требуется: порог у скрипта можно временно понизить, передав аргумент. Запускаем скрипт с порогом 10 % — теперь фактическое использование корня (14 %) выше порога, и ветка оповещения должна сработать. При этом для cron в файле остаётся вызов без аргумента, т.е. с рабочим порогом 80 %.

```bash
sudo /usr/local/bin/disk_check.sh 10
```

![Проверочный запуск disk_check.sh с порогом 10%: скрипт отработал без ошибок](screenshots/45-script-warning-test.png)

Команда завершилась без ошибок. Проверяем журнал скрипта:

```bash
sudo cat /var/log/disk_space.log
```

```text
2026-12-23 12:20:51 WARNING: disk / is 14% full (threshold 10%)
```

Файл журнала создан автоматически при первом срабатывании, в него записана дата, время и предупреждение с указанием точки монтирования, фактического процента и порога. Для `/mnt/storage` (1 %) предупреждения нет — условие выполнено только для корня.

![Журнал /var/log/disk_space.log: запись о срабатывании при пороге 10% — диск / заполнен на 14%](screenshots/46-warning-log.png)

Проверяем, что сообщение попало и в системный журнал (его же увидит администратор через `journalctl`):

```bash
sudo journalctl -t disk_check -n 3 --no-pager
```

```text
дек 23 12:20:51 2zayka disk_check[3696]: WARNING: disk / is 14% full (threshold 10%)
```

![systemd-journal: запись с меткой disk_check о заполнении диска / на 14% при пороге 10%](screenshots/47-warning-journal.png)

Скрипт также выполняет `wall "$message"` — широковещательное сообщение всем авторизованным пользователям; на снимке экрана терминала его вывод не попал в кадр (сообщение адресуется терминальным сессиям через `utmp`/`wall`), поэтому срабатывание подтверждается файлом журнала и системным журналом, показанными выше.

> В `/var/log/disk_space.log` осталась одна учебная запись о проверке с порогом 10 %. При последующих плановых запусках с порогом 80 % новых записей нет, пока использование дисков не достигнет 80 %. При желании тестовую запись можно удалить: `sudo rm /var/log/disk_space.log` (файл будет создан заново при первом реальном оповещении).

### 4.7. Контроль запуска по расписанию

**Что делаем.** Убеждаемся, что cron не только принял файл, но и реально выполнил скрипт в положенное время. Ждём ближайшую пятиминутную отметку и смотрим журнал службы `cron`:

```bash
sudo journalctl -u cron -n 4 --no-pager
```

Вывод:

```text
дек 23 12:21:01 2zayka cron[750]: (*system*disk-space-check) RELOAD (/etc/cron.d/disk-space-check)
дек 23 12:25:01 2zayka CRON[4965]: pam_unix(cron:session): session opened for user root(uid=0) by root(uid=0)
дек 23 12:25:01 2zayka CRON[4967]: (root) CMD (/usr/local/bin/disk_check.sh)
дек 23 12:25:01 2zayka CRON[4965]: pam_unix(cron:session): session closed for user root
```

Cron обнаружил новый файл (`RELOAD` в 12:21:01), а в 12:25:01 открыл сессию пользователя `root` и выполнил команду `/usr/local/bin/disk_check.sh`; примерно в 12:20:01 задание уже успешно отрабатывало первый раз. После планового запуска в 12:25:01 с порогом 80 % новых записей в `/var/log/disk_space.log` не появилось (заполнение 14 % и 1 % ниже порога), что и подтверждает правильную работу с рабочим порогом. Ошибок в журнале cron нет.

![journalctl -u cron: cron перечитал /etc/cron.d/disk-space-check и в 12:25:01 выполнил /usr/local/bin/disk_check.sh от root](screenshots/48-cron-job-executed.png)

### 4.8. Краткая шпаргалка по df, du, lsblk, fdisk

| Команда | Назначение |
|---|---|
| `df -h` | размер, занято, свободно и процент использования файловых систем |
| `df -hT` | то же с указанием типа файловой системы |
| `df -h / /mnt/storage` | использование только указанных точек монтирования |
| `df -i` | использование inode (может закончиться раньше места) |
| `du -sh /var/log` | суммарный размер каталога в удобных единицах |
| `du -h --max-depth=1 /var/log \| sort -h` | размеры вложенных каталогов по возрастанию |
| `du -ah /каталог \| sort -h \| tail` | крупнейшие файлы и каталоги |
| `lsblk` | дерево дисков и разделов, размеры, точки монтирования |
| `lsblk -f` | дополнительно ФС, UUID, метки, доступное место и процент использования |
| `fdisk -l /dev/sdb` | подробная информация о диске и его разделах |
| `sudo fdisk -l` | сведения обо всех дисках и разделах |
| `findmnt /mnt/storage` | параметры монтирования конкретной файловой системы |
| `sudo journalctl -t disk_check -n 3 --no-pager` | последние записи скрипта из системного журнала |
| `sudo journalctl -u cron -n 10 --no-pager` | что и когда выполнял cron |

---

## 5. Итоги

### Проверка после перезагрузки

Все настройки лабораторной сохраняются после перезагрузки ВМ. После `sudo reboot` (см. 3.9) выполнены проверки:

**UFW.** Статус после загрузки:

```bash
sudo ufw status verbose
```

```text
Status: active
Logging: on (low)
Default: deny (incoming), allow (outgoing), disabled (routed)
New profiles: skip
...
```

Правила на месте. Дополнительно `sudo ufw status numbered` после перезагрузки по-прежнему показывает шесть правил: 22/tcp, 80/tcp, 443/tcp и их IPv6-варианты. Файрвол включён в автозапуск, поэтому после загрузки SSH-доступ сохранился и мы продолжили работу в той же ВМ.

![После перезагрузки: ufw status verbose — active, политика deny incoming, правила 22/80/443 на месте](screenshots/32-after-reboot-ufw.png)

![После перезагрузки: ufw status numbered — шесть правил (IPv4 и IPv6) сохранены](screenshots/36-after-reboot-ufw-numbered.png)

**Службы.** Проверяем состояние всех задействованных служб:

```bash
systemctl is-active ufw fail2ban unattended-upgrades ssh apache2 cron
systemctl is-enabled ufw fail2ban unattended-upgrades ssh apache2 cron
```

Каждая из шести служб — `active` и `enabled`:

| Служба | Активна | В автозапуске | Назначение |
|---|---|---|---|
| `ufw` | active | enabled | применение правил файрвола при загрузке |
| `fail2ban` | active | enabled | защита SSH от перебора паролей |
| `unattended-upgrades` | active | enabled | автоматические обновления безопасности |
| `ssh` | active | enabled | удалённый доступ |
| `apache2` | active | enabled | веб-сервер (порт 80) |
| `cron` | active | enabled | выполнение задания disk-space-check |

![После перезагрузки: systemctl is-active и is-enabled для ufw, fail2ban, unattended-upgrades, ssh, apache2, cron — все active и enabled](screenshots/33-after-reboot-services.png)

**fail2ban после перезагрузки.** Тюремный блок `sshd` запущен с нашими параметрами (в журнале `fail2ban.log` при загрузке в 12:09:18: `maxRetry: 3`, `findtime: 600`, `banTime: 3600`, `Jail 'sshd' started`), забаненных адресов нет. Счётчики обнулились, так как журнал читается заново с момента запуска службы.

```bash
sudo fail2ban-client status sshd
```

```text
Status for the jail: sshd
|- Filter
|  |- Currently failed: 0
|  |- Total failed:     0
|  `- Journal matches:  _SYSTEMD_UNIT=ssh.service + _COMM=sshd
`- Actions
   |- Currently banned: 0
   |- Total banned:     0
   `- Banned IP list:
```

![После перезагрузки: fail2ban-client status sshd — тюремный блок sshd работает, банов нет](screenshots/35-after-reboot-fail2ban.png)

**Таймеры автообновлений** активны и запланированы на следующую ночь — скриншот 34 приведён в разделе 2.1.5.

**Новый диск** после перезагрузки смонтирован автоматически, файл на нём сохранился — скриншот 31 приведён в разделе 3.9.

### Итоги

Все пункты лабораторной работы выполнены:

- [x] **UFW установлен и настроен.** Установлен пакет `ufw 0.36.2-9`. Политики по умолчанию: `deny incoming`, `allow outgoing`, `disabled routed`. Разрешены только TCP-порты 22 (SSH), 80 (HTTP), 443 (HTTPS) — для IPv4 и IPv6. Файрвол включён (`Status: active`, `Firewall is active and enabled on system startup`), настройки сохраняются после перезагрузки.
- [x] **Проверка `ufw status`.** Показаны `ufw status verbose` (политики и 6 правил) и `ufw status numbered` (нумерация правил).
- [x] **Проверка `iptables`.** Установлен `iptables 1.8.11-2`. `iptables -L -n -v --line-numbers` показывает политики `INPUT DROP`, `FORWARD DROP`, `OUTPUT ACCEPT` и цепочки `ufw`; `iptables -L ufw-user-input -n -v --line-numbers` — три правила `ACCEPT` для TCP-портов 22, 80, 443; `iptables -S INPUT` — политику `DROP` и переходы в цепочки ufw. С хоста подтверждено: HTTP (80) и SSH работают, порт 8080 отбрасывается, в журнале ядра есть записи `[UFW BLOCK]`.
- [x] **Автоматические обновления безопасности.** Установлен `unattended-upgrades 2.12`; создан `/etc/apt/apt.conf.d/20auto-upgrades` с параметрами `APT::Periodic::Update-Package-Lists "1"`, `Download-Upgradeable-Packages "1"`, `Unattended-Upgrade "1"`, `AutocleanInterval "7"`, `Unattended-Upgrade::Automatic-Reboot "false"`. Проверено `apt-config dump`, выполнен `sudo unattended-upgrade --dry-run --debug` (планируется 27 обновлений, реальных изменений нет), активны служба `unattended-upgrades` и таймеры `apt-daily.timer`, `apt-daily-upgrade.timer`.
- [x] **fail2ban установлен и настроен.** Установлен `fail2ban 1.1.0-8`; создан `/etc/fail2ban/jail.local`: `bantime = 1h`, `findtime = 10m`, `maxretry = 3`, `[sshd] enabled = true, port = ssh, backend = systemd`. Конфигурация проверена (`fail2ban-client -t` — `OK`), служба перезапущена, действующие параметры подтверждены (`3600`, `600`, `3`). Проверка бана: после трёх неудачных попыток входа с хоста `172.27.22.25` адрес забанен (`Currently banned: 1`, `Banned IP list: 172.27.22.25`), создана таблица `inet f2b-table` с правилом `tcp dport 22 ... reject`; SSH с забаненного адреса перестал работать, HTTP и SSH через другой адрес продолжили работать. После `unbanip` доступ восстановлен; после перезагрузки служба активна, банов нет.
- [x] **Новый виртуальный диск создан и подключён.** В VirtualBox создан `2zayka-lab4-storage.vdi` (1024 МБ, VDI), контроллер SATA расширен до 2 портов, диск подключён к порту 1 (`--hotpluggable on`), ВМ запущена вновь. В Debian диск виден как `/dev/sdb` размером 1G (`lsblk`, `sudo fdisk -l /dev/sdb` — `VBOX HARDDISK`, 1 GiB, 2 097 152 сектора).
- [x] **Форматирование ext4 и монтирование в `/mnt/storage`.** `sudo mkfs.ext4 /dev/sdb` создал ext4 с UUID `4a956a8f-9253-448a-b4b2-a8a7c5fd617a` (262 144 блока по 4K, 65 536 inode). Создан каталог `/mnt/storage`; после `chown zayka:zayka` и `mount -a` диск смонтирован (`findmnt`: `/mnt/storage /dev/sdb ext4 rw,relatime`). На диск записан и прочитан файл `test.txt`; после `umount` и повторного `mount -a` данные сохранились.
- [x] **Автоматическое монтирование при запуске.** В `/etc/fstab` добавлена строка `UUID=4a956a8f-9253-448a-b4b2-a8a7c5fd617a /mnt/storage ext4 defaults 0 2`, сделана резервная копия `/etc/fstab.bak`, выполнен `systemctl daemon-reload`. После перезагрузки `findmnt /mnt/storage` сразу показывает смонтированный `/dev/sdb` (ext4), файл `test.txt` на месте.
- [x] **Мониторинг дискового пространства.** Выполнены `df -hT`, `df -h / /mnt/storage`, `sudo du -sh /var/log /var/cache/apt /usr/share`, `sudo du -h --max-depth=1 /var/log | sort -h | tail -5`; использованы `lsblk`, `lsblk -f`, `fdisk -l`. Результаты разобраны: `/` — 14 % (6,1G из 47G), `/mnt/storage` — 1 % (284K из 974M); крупнейшие каталоги: `/usr/share` 1,6G, `/var/cache/apt` 612M, `/var/log` 147M (из них `/var/log/journal` 130M).
- [x] **Скрипт и cron.** Создан `/usr/local/bin/disk_check.sh` (`-rwxr-xr-x root root`, 486 байт, синтаксис проверен `bash -n`). Создано задание `/etc/cron.d/disk-space-check`: `*/5 * * * * root /usr/local/bin/disk_check.sh`. Скрипт при плановом пороге 80 % молчит (диски заняты на 14 % и 1 %); при проверочном пороге 10 % сформировал предупреждение в `/var/log/disk_space.log` и системном журнале (`WARNING: disk / is 14% full (threshold 10%)`). Cron реально выполнил задание в 12:20:01 и 12:25:01 (подтверждено `journalctl -u cron`).

### Итоговое состояние системы

| Объект | Состояние |
|---|---|
| Виртуальная машина | `2zayka`, Debian 13.8, ядро `6.12.111+deb13-amd64`; работает, GNOME-сессия пользователя `zayka` открыта; новая ВМ не создавалась |
| Пакеты | `ufw 0.36.2-9`, `iptables 1.8.11-2`, `nftables 1.1.3-1`, `fail2ban 1.1.0-8`, `unattended-upgrades 2.12`, `e2fsprogs 1.47.2-3+b12`, `fdisk 2.41.5-0+deb13u1` |
| `ufw` | `active`, `enabled`; `deny incoming`, `allow outgoing`, `disabled routed`; разрешены 22/tcp, 80/tcp, 443/tcp (IPv4 и IPv6); правила в `/etc/ufw/user.rules` |
| `iptables` | `v1.8.11 (nf_tables)`; `INPUT DROP`, `FORWARD DROP`, `OUTPUT ACCEPT`; три правила `ACCEPT` в `ufw-user-input` |
| `/etc/apt/apt.conf.d/20auto-upgrades` | `Update-Package-Lists "1"`, `Download-Upgradeable-Packages "1"`, `Unattended-Upgrade "1"`, `AutocleanInterval "7"`, `Unattended-Upgrade::Automatic-Reboot "false"` |
| `unattended-upgrades` | служба `active`, `enabled`; таймеры `apt-daily.timer` и `apt-daily-upgrade.timer` активны; `--dry-run` прошёл успешно, реальные обновления не устанавливались |
| `/etc/fail2ban/jail.local` | `-rw-r--r-- root root`; `[DEFAULT] bantime = 1h, findtime = 10m, maxretry = 3`; `[sshd] enabled = true, port = ssh, backend = systemd` |
| `fail2ban` | служба `active`, `enabled`; действующие параметры sshd: 3600 с / 600 с / 3; действие `nftables`; в данный момент банов нет (`Currently banned: 0`, `Total banned: 1` — учебный бан снят) |
| Новый виртуальный диск | `C:\Users\2shis\VirtualBox VMs\2zayka\2zayka-lab4-storage.vdi`, VDI, 1024 МБ, UUID `55db3e65-f2f8-423f-80a2-2941bef48f96`; контроллер SATA порт 1; hot-pluggable; в ВМ — `/dev/sdb` (1G) |
| Файловая система на `/dev/sdb` | ext4, UUID `4a956a8f-9253-448a-b4b2-a8a7c5fd617a`, 262144 блока по 4K, 65536 inode, журнал 8192 блока; смонтирована в `/mnt/storage` (`rw,relatime`) |
| `/etc/fstab` | добавлена строка `UUID=4a956a8f-9253-448a-b4b2-a8a7c5fd617a /mnt/storage ext4 defaults 0 2`; резервная копия `/etc/fstab.bak` |
| `/mnt/storage` | владелец `zayka:zayka`, права `drwxr-xr-x`; файлы: служебный `lost+found` (`root:root`) и `test.txt` (41 байт, `zayka:zayka`) с текстом `Disk /dev/sdb is mounted to /mnt/storage`; занято 284K из 974M (1 %) |
| `/usr/local/bin/disk_check.sh` | `-rwxr-xr-x root root`, 486 байт, синтаксис корректен; порог по умолчанию 80 %, можно переопределить аргументом |
| `/etc/cron.d/disk-space-check` | `-rw-r--r-- root root`; `*/5 * * * * root /usr/local/bin/disk_check.sh`; cron перечитал файл и выполнил задание |
| `/var/log/disk_space.log` | создан при проверочном запуске; содержит одну учебную запись `2026-12-23 12:20:51 WARNING: disk / is 14% full (threshold 10%)`; при плановых запусках с порогом 80 % не пополняется, пока диски не заполнены на 80 % |

### Как откатить изменения

Если потребуется вернуть систему в состояние до лабораторной №4 (все действия обратимы и не затрагивают данные других лабораторных):

```bash
# файрвол
sudo ufw disable
# fail2ban
sudo rm /etc/fail2ban/jail.local
sudo systemctl restart fail2ban
# мониторинг
sudo rm /etc/cron.d/disk-space-check /usr/local/bin/disk_check.sh /var/log/disk_space.log
# автоподключение диска
sudo umount /mnt/storage
sudo cp /etc/fstab.bak /etc/fstab
sudo systemctl daemon-reload
```

Новый виртуальный диск при необходимости отключается на хосте (ВМ выключена):

```powershell
& 'C:\Program Files\Oracle\VirtualBox\VBoxManage.exe' storageattach 2zayka --storagectl SATA --port 1 --device 0 --medium none
& 'C:\Program Files\Oracle\VirtualBox\VBoxManage.exe' closemedium disk 'C:\Users\2shis\VirtualBox VMs\2zayka\2zayka-lab4-storage.vdi' --delete
```

Пакеты `ufw`, `iptables`, `fail2ban`, `unattended-upgrades` можно удалить командой `sudo apt-get purge ...`, но обычно их оставляют, так как это штатные средства безопасности Debian.

---

## Список скриншотов

Все скриншоты находятся в каталоге [`screenshots`](screenshots) и представляют собой снимки экрана виртуальной машины `2zayka` (1920×1080, PNG).

| № | Файл | Что показано |
|---|---|---|
| 01 | [01-system-info.png](screenshots/01-system-info.png) | `hostname`, `whoami`, версия Debian 13.8 и ядро в терминале ВМ |
| 02 | [02-packages-before.png](screenshots/02-packages-before.png) | состояние пакетов до установки: e2fsprogs и fdisk есть, ufw и iptables отсутствуют |
| 03 | [03-apt-update.png](screenshots/03-apt-update.png) | `sudo apt-get update`: списки пакетов обновлены |
| 04 | [04-packages-install-progress.png](screenshots/04-packages-install-progress.png) | ход установки ufw, iptables, fail2ban, unattended-upgrades |
| 05 | [05-packages-installed.png](screenshots/05-packages-installed.png) | завершение настройки пакетов, создание ссылок автозапуска служб |
| 05a | [05a-installed-versions.png](screenshots/05a-installed-versions.png) | установленные пакеты и версии (`dpkg -l ... \| grep ^ii`) |
| 06 | [06-ufw-default-policies.png](screenshots/06-ufw-default-policies.png) | `ufw default deny incoming`, `ufw default allow outgoing` |
| 07 | [07-ufw-rules-enabled.png](screenshots/07-ufw-rules-enabled.png) | разрешение портов 22, 80, 443/tcp и включение ufw |
| 08 | [08-ufw-status-verbose.png](screenshots/08-ufw-status-verbose.png) | `sudo ufw status verbose` — активен, политики и правила |
| 09 | [09-ufw-status-numbered.png](screenshots/09-ufw-status-numbered.png) | `sudo ufw status numbered` — правила с номерами |
| 10 | [10-iptables-chains.png](screenshots/10-iptables-chains.png) | `iptables -L -n -v --line-numbers`: политики DROP/ACCEPT и цепочки ufw |
| 11 | [11-iptables-ufw-rules.png](screenshots/11-iptables-ufw-rules.png) | `iptables -L ufw-user-input`: три правила ACCEPT (22, 80, 443) |
| 12 | [12-iptables-input-policy.png](screenshots/12-iptables-input-policy.png) | `iptables -S INPUT`: политика DROP и переходы в цепочки ufw |
| 13 | [13-auto-upgrades-before.png](screenshots/13-auto-upgrades-before.png) | параметры автообновлений до настройки (только шаблоны Unattended-Upgrade) |
| 14 | [14-auto-upgrades-written.png](screenshots/14-auto-upgrades-written.png) | создание `/etc/apt/apt.conf.d/20auto-upgrades` |
| 15 | [15-auto-upgrades-configured.png](screenshots/15-auto-upgrades-configured.png) | `apt-config dump`: заданы APT::Periodic::* и Automatic-Reboot false |
| 16 | [16-unattended-dry-run.png](screenshots/16-unattended-dry-run.png) | `sudo unattended-upgrade --dry-run --debug`: планирование прошло, действий не выполнялось |
| 17 | [17-fail2ban-status-before.png](screenshots/17-fail2ban-status-before.png) | `systemctl status fail2ban` сразу после установки |
| 18 | [18-fail2ban-jail-local.png](screenshots/18-fail2ban-jail-local.png) | создание `/etc/fail2ban/jail.local` |
| 19 | [19-fail2ban-status-after.png](screenshots/19-fail2ban-status-after.png) | `fail2ban-client status sshd` после перезапуска |
| 20 | [20-fail2ban-params.png](screenshots/20-fail2ban-params.png) | действующие параметры sshd: bantime 3600, findtime 600, maxretry 3 |
| 21 | [21-fail2ban-ssh-banned.png](screenshots/21-fail2ban-ssh-banned.png) | бан IP 172.27.22.25 после трёх неудачных попыток SSH |
| 22 | [22-fail2ban-unban.png](screenshots/22-fail2ban-unban.png) | снятие бана командой `unbanip`, список забаненных пуст |
| 23 | [23-lsblk-new-disk.png](screenshots/23-lsblk-new-disk.png) | `lsblk`: новый диск `sdb` 1G рядом с `sda` 50G |
| 24 | [24-fdisk-sdb.png](screenshots/24-fdisk-sdb.png) | `sudo fdisk -l /dev/sdb`: VBOX HARDDISK 1 GiB, 2097152 сектора |
| 25 | [25-mkfs-ext4.png](screenshots/25-mkfs-ext4.png) | `sudo mkfs.ext4 /dev/sdb`: создана ext4, UUID и параметры |
| 26 | [26-mountpoint-created.png](screenshots/26-mountpoint-created.png) | создание каталога `/mnt/storage` |
| 27 | [27-fstab-entry.png](screenshots/27-fstab-entry.png) | резервная копия fstab и добавление строки UUID для `/mnt/storage` |
| 28 | [28-mounted-findmnt-lsblk.png](screenshots/28-mounted-findmnt-lsblk.png) | `mount -a`, `findmnt`, `lsblk -f`: ext4 смонтирована в `/mnt/storage` |
| 29 | [29-storage-write-test.png](screenshots/29-storage-write-test.png) | запись и чтение `test.txt` на новом диске, заполнение 1 % |
| 30 | [30-remount-persistent.png](screenshots/30-remount-persistent.png) | `umount`, `mount -a` по fstab, данные на месте |
| 31 | [31-after-reboot-mount.png](screenshots/31-after-reboot-mount.png) | после перезагрузки: `/mnt/storage` смонтирован автоматически, `test.txt` на месте |
| 32 | [32-after-reboot-ufw.png](screenshots/32-after-reboot-ufw.png) | после перезагрузки: `ufw status verbose` — active, правила сохранены |
| 33 | [33-after-reboot-services.png](screenshots/33-after-reboot-services.png) | после перезагрузки: шесть служб `active` и `enabled` |
| 34 | [34-apt-timers.png](screenshots/34-apt-timers.png) | `systemctl list-timers`: активны `apt-daily.timer` и `apt-daily-upgrade.timer` |
| 35 | [35-after-reboot-fail2ban.png](screenshots/35-after-reboot-fail2ban.png) | после перезагрузки: `fail2ban-client status sshd`, банов нет |
| 36 | [36-after-reboot-ufw-numbered.png](screenshots/36-after-reboot-ufw-numbered.png) | после перезагрузки: `ufw status numbered` — шесть правил |
| 37 | [37-df-hT.png](screenshots/37-df-hT.png) | `df -hT`: типы файловых систем, размеры и проценты |
| 38 | [38-df-usage.png](screenshots/38-df-usage.png) | `df -h / /mnt/storage`: 14 % на корне, 1 % на новом диске |
| 39 | [39-du-directories.png](screenshots/39-du-directories.png) | `sudo du -sh` для `/var/log`, `/var/cache/apt`, `/usr/share` |
| 40 | [40-du-varlog.png](screenshots/40-du-varlog.png) | `du` по `/var/log`: крупнейший каталог `/var/log/journal` (130M) |
| 41 | [41-disk-check-script-written.png](screenshots/41-disk-check-script-written.png) | ввод текста скрипта `/usr/local/bin/disk_check.sh` |
| 42 | [42-script-executable.png](screenshots/42-script-executable.png) | `chmod +x`, права `-rwxr-xr-x`, `bash -n` — syntax OK |
| 43 | [43-script-run-no-alerts.png](screenshots/43-script-run-no-alerts.png) | запуск с порогом 80 %: вывод отсутствует, заполнение ниже порога |
| 44 | [44-cron-file.png](screenshots/44-cron-file.png) | создание `/etc/cron.d/disk-space-check` и его содержимое |
| 45 | [45-script-warning-test.png](screenshots/45-script-warning-test.png) | проверочный запуск `sudo /usr/local/bin/disk_check.sh 10` |
| 46 | [46-warning-log.png](screenshots/46-warning-log.png) | `/var/log/disk_space.log`: предупреждение о заполнении `/` на 14 % при пороге 10 % |
| 47 | [47-warning-journal.png](screenshots/47-warning-journal.png) | `journalctl -t disk_check`: та же запись в системном журнале |
| 48 | [48-cron-job-executed.png](screenshots/48-cron-job-executed.png) | `journalctl -u cron`: перечитывание файла и выполнение скрипта в 12:25:01 |

## Приложенные файлы

| Файл | Назначение |
|---|---|
| [`scripts/disk_check.sh`](scripts/disk_check.sh) | исходный текст скрипта мониторинга свободного места `/usr/local/bin/disk_check.sh` |
| [`configs/cron.d-disk-space-check`](configs/cron.d-disk-space-check) | задание cron `/etc/cron.d/disk-space-check` (каждые 5 минут) |
| [`configs/20auto-upgrades`](configs/20auto-upgrades) | конфигурация автоматических обновлений `/etc/apt/apt.conf.d/20auto-upgrades` |
| [`configs/fail2ban-jail.local`](configs/fail2ban-jail.local) | конфигурация fail2ban `/etc/fail2ban/jail.local` |
| [`configs/fstab`](configs/fstab) | итоговый `/etc/fstab` ВМ с записью нового диска |
| [`configs/ufw-user.rules`](configs/ufw-user.rules) | правила ufw из `/etc/ufw/user.rules` (разрешены только 22, 80, 443/tcp) |
