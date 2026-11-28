-- Подключение A, база planetarium_shard.
SELECT pg_is_in_recovery(); -- false
SELECT application_name, client_addr, state, sync_state,
       sent_lsn, write_lsn, flush_lsn, replay_lsn,
       pg_wal_lsn_diff(sent_lsn, replay_lsn) AS replay_lag_bytes
FROM pg_stat_replication;

-- Подключение A_replica, база planetarium_shard.
SELECT pg_is_in_recovery(); -- true
SELECT pg_last_wal_receive_lsn(), pg_last_wal_replay_lsn();

-- На A_replica приостановить применение.
SELECT pg_wal_replay_pause();
SELECT pg_get_wal_replay_pause_state();

-- На A изменить контрольную строку и COMMIT.
UPDATE planetarium.presenter
SET topic = 'Просто контроль'
WHERE person_id = 200001;

SELECT * FROM planetarium.presenter WHERE person_id = 200001;

-- Сравнить строку на A и A_replica в новых транзакциях, затем на A_replica:
SELECT pg_wal_replay_resume();
SELECT pg_get_wal_replay_pause_state();

-- После синхронизации остановить только A:
-- docker compose -f lab4/docker-compose.yml stop shard-a
-- Чтение A_replica продолжает работать; запись запрещена, потому что это standby.
-- docker compose -f lab4/docker-compose.yml start shard-a
