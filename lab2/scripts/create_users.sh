#!/bin/bash
# Скрипт автоматического создания пользователей и групп из текстового файла.
# Формат строки файла: имя_пользователя:группа
# Пример: ivan:developers

FILE="${1:-users.txt}"

if [ ! -f "$FILE" ]; then
    echo "Файл $FILE не найден"
    exit 1
fi

while IFS=: read -r username groupname || [ -n "$username" ]; do
    # пропускаем пустые строки и комментарии
    [[ -z "$username" || "$username" == \#* ]] && continue

    # создаём группу, если её ещё нет
    if ! getent group "$groupname" > /dev/null; then
        groupadd "$groupname"
        echo "Создана группа: $groupname"
    else
        echo "Группа уже существует: $groupname"
    fi

    # создаём пользователя, если его ещё нет
    if id "$username" > /dev/null 2>&1; then
        echo "Пользователь уже существует: $username"
    else
        useradd -m -s /bin/bash -G "$groupname" "$username"
        echo "Создан пользователь: $username (группа $groupname)"
    fi
done < "$FILE"
