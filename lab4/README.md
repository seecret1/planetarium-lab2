# Лабораторная работа 4

Контур продолжает вариант 19 «Планетарий» и разворачивает четыре отдельных
экземпляра PostgreSQL 18. Основная операция `booking` содержит 2 000 000 строк,
а `booking_status_history` — 4 000 000 связанных строк.

## Архитектура

| Узел | Контейнер | Порт хоста | База | Назначение |
|---|---|---:|---|---|
| C | `planetarium-lab4-c` | 5440 | `planetarium_coord` | координатор и издатель справочника |
| A | `planetarium-lab4-a` | 5441 | `planetarium_shard` | чётные `session_id`, 6 непустых партиций |
| B | `planetarium-lab4-b` | 5442 | `planetarium_shard` | нечётные `session_id`, 6 непустых партиций |
| A_replica | `planetarium-lab4-a-replica` | 5443 | `planetarium_shard` | физическая read-only копия A |
| B logical DB | узел B | 5442 | `planetarium_lookup` | логическая копия `presenter` из C |

Учебные подключения используют `postgres/postgres`. Пароли репликации находятся
в Compose-файле как демонстрационные значения и не предназначены для production.

## Решения по данным

- Ключ партиционирования — `booking.id`: диапазон сохраняет исходный первичный
  ключ и даёт шесть непустых диапазонных частей на каждом шарде.
- Ключ шардирования — чётность `session_id`: бронирование, сеанс и история
  находятся на одном физическом узле. A хранит чётные сеансы, B — нечётные.
- Правило М «число активных бронирований не превышает вместимость» реализует
  триггер с транзакционной advisory-блокировкой по `session_id`. Две параллельные
  записи одного последнего места сериализуются, и вторая отклоняется.
- C использует `postgres_fdw` и внешние LIST-партиции. Фильтр по чётности
  `session_id` отсекает второй шард; вставка через родителя маршрутизируется тем
  же правилом.
- Физическая реплика создаётся `pg_basebackup` и удерживает WAL постоянным
  физическим слотом `a_replica_slot`.
- Логическая публикация содержит только `planetarium.presenter`; подписчик
  находится в отдельной базе `planetarium_lookup` на B.

## Запуск

Требуются Docker Desktop с Linux containers и Compose v2. Первый запуск создаёт
6 миллионов строк и физическую базовую копию, поэтому занимает заметно больше
времени, чем последующие запуски.

```powershell
./scripts/lab4/start.ps1
```

Проверить состояние:

```powershell
docker compose -f lab4/docker-compose.yml ps
docker logs planetarium-lab4-logical-setup
```

## Порядок демонстрации

1. На A и B выполнить `04_integrity_checks.sql`.
2. На одном шарде выполнить `05_partition_demo.sql`.
3. На C выполнить `06_sharding_demo.sql` и разобрать `Foreign Scan` и `Remote SQL`.
4. В двух вкладках A выполнить `07_capacity_concurrency_demo.sql`.
5. На A и A_replica выполнить `08_physical_replication_demo.sql`.
6. На C и в базе `planetarium_lookup` узла B выполнить
   `09_logical_replication_demo.sql`.
7. Выполнить `10_final_checks.sql` и вернуть стенд в штатное состояние.

Все SQL-файлы содержат в первой строке узел и базу, на которых их нужно запускать.

## Остановка и восстановление

Остановка без удаления данных:

```powershell
docker compose -f lab4/docker-compose.yml stop
```

Повторный запуск:

```powershell
docker compose -f lab4/docker-compose.yml up -d
```

Полный сброс лабораторного контура удаляет только тома проекта
`planetarium-lab4` и заново генерирует данные:

```powershell
./scripts/lab4/reset.ps1
```

Файлы и тома лабораторных 1–3 не затрагиваются.
