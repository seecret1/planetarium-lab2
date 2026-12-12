# Лабораторная работа 5

Отдельный контур PostgreSQL 18 для варианта 19 «Планетарий». Он не изменяет
данные лабораторных 1–4. Внутри реализованы роли, минимальные права, RLS для
областей A/B, TLS с SCRAM-SHA-256, тайм-аут и параметризованный поиск.

## Запуск

```powershell
.\lab5\scripts\start.ps1
```

Подключение администратора: `localhost:5450`, база `planetarium_lab5`,
пользователь `postgres`, пароль `postgres`, SSL mode `verify-full`, корневой
сертификат `lab5/certs/ca.crt`.

Учебные подключения:

| Роль | Пароль | Назначение |
|---|---|---|
| `analyst` | `analyst_pass` | открытые столбцы обеих областей |
| `operator_a` | `operator_a_pass` | строки области A |
| `operator_b` | `operator_b_pass` | строки области B |

Для всех подключений используйте Host `localhost`, Port `5450`, Database
`planetarium_lab5`, SSL mode `verify-full` и Root certificate
`lab5/certs/ca.crt`.

## Демонстрация

1. Администратором выполнить `01_rights_matrix.sql`.
2. В новом TLS-подключении analyst выполнить `02_analyst_checks.sql`.
3. Администратором выполнить `03_revoke_demo.sql`, затем подтвердить отказ
   закрытого столбца в новом подключении analyst.
4. В отдельных подключениях выполнить `04_operator_a_checks.sql` и
   `05_operator_b_checks.sql`.
5. По одной команде выполнить `06_timeout.sql`.
6. Под analyst выполнить `07_prepared_search.sql`.
7. Администратором выполнить `08_final_checks.sql`.

Прямые запросы к `booking_area_a` и `booking_area_b` обычным ролям запрещены.
Рабочие запросы выполняются к родительской таблице `planetarium.booking`, где
действуют политики RLS.

## Сброс

```powershell
.\lab5\scripts\reset.ps1
```

Команда удаляет только тома проекта `planetarium-lab5`.
