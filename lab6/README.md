# Лабораторная работа 6

Отдельный контур PostgreSQL 18 для восстановления одной таблицы варианта
«Планетарий». Работа не меняет данные лабораторных 1–5.

## Автоматическое выполнение

```powershell
.\lab6\scripts\run.ps1
```

Сценарий:

1. создаёт `public.lab6_control` в `planetarium_lab6`;
2. добавляет `1, Звёздное небо`;
3. сохраняет только эту таблицу в Custom-архив `backup/lab6.dump`;
4. после архива добавляет `2, Глубокий космос` и удаляет id 1;
5. создаёт `lab6_restore` и восстанавливает туда архив;
6. возвращает id 1 из восстановленной базы в рабочую.

Финальное состояние:

| База | Строки |
|---|---|
| `planetarium_lab6` | id 1 и id 2 |
| `lab6_restore` | только id 1 |

Подключение: Host `localhost`, Port `5460`, Username `postgres`, Password
`postgres`. Для проверки используйте `sql/02_checks_working.sql` и
`sql/03_checks_restore.sql`.

## Отдельное создание резервной копии

После создания `public.lab6_control` сохранить только эту таблицу в
Custom-архив можно отдельной командой:

```powershell
.\lab6\scripts\backup.ps1
```

Скрипт сначала создаёт и проверяет временный архив, а затем безопасно заменяет
`backup/lab6.dump`. При необходимости базу и таблицу можно указать явно:

```powershell
.\lab6\scripts\backup.ps1 -Database planetarium_lab6 -Table public.lab6_control -OutputFile lab6.dump
```

## Повторная демонстрация восстановления

```powershell
.\lab6\scripts\restore-demo.ps1 -Database lab6_restore_demo
```

Команда создаст новую пустую базу и восстановит в неё сохранённый архив.
Другой архив из каталога `backup` можно передать параметром `-DumpFile`.

## Ручная демонстрация в pgAdmin

Команды находятся в `sql/01_manual_workflow.sql`. После первой вставки нажмите
правой кнопкой на `public.lab6_control`, выберите `Backup`, формат `Custom` и
файл `lab6.dump`. После изменения рабочей таблицы создайте пустую базу и
выполните `Restore` именно в неё.

## Сброс

```powershell
.\lab6\scripts\reset.ps1
```
