-- 1. На C, база planetarium_coord.
SELECT pubname, puballtables FROM pg_publication;
SELECT slot_name, slot_type, active, wal_status,
       pg_wal_lsn_diff(pg_current_wal_lsn(), restart_lsn) AS retained_wal_bytes
FROM pg_replication_slots;

SELECT p.pubname, schemaname, tablename
FROM pg_publication p
JOIN pg_publication_tables pt ON pt.pubname = p.pubname;

-- Контрольная строка передаётся INSERT -> UPDATE -> DELETE.
INSERT INTO planetarium.presenter(person_id, topic)
VALUES (299999, 'Контроль логической репликации');
UPDATE planetarium.presenter
SET topic = 'Контроль логической репликации обновлён'
WHERE person_id = 299999;
DELETE FROM planetarium.presenter WHERE person_id = 299999;

-- 2. На B, отдельная база planetarium_lookup.
SELECT subname, pid, received_lsn, latest_end_lsn,
       now() - latest_end_time AS apply_delay
FROM pg_stat_subscription;
SELECT srrelid::regclass, srsubstate, srsublsn
FROM pg_subscription_rel;

SELECT
    subname,
    subenabled
FROM pg_subscription;

-- Опыт с паузой (B/planetarium_lookup):
-- ALTER SUBSCRIPTION presenter_from_c DISABLE;
-- На C: UPDATE planetarium.presenter SET topic = topic || ' пауза'
--       WHERE person_id = 200001;
-- На B показать старое значение, затем:
-- ALTER SUBSCRIPTION presenter_from_c ENABLE;
-- Дождаться нового значения и сравнить снова.

-- Граница публикации: booking не входит в presenter_publication.
-- Изменение booking на C уйдёт на физический шард через FDW,
-- но не появится в planetarium_lookup.
