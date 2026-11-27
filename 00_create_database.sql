-- Выполняется из административной базы postgres.
-- Роль planetarium_owner уже создавалась в лабораторной работе 2.
DROP DATABASE IF EXISTS planetarium_lab3 WITH (FORCE);

CREATE DATABASE planetarium_lab3
    OWNER planetarium_owner
    ENCODING 'UTF8';

-- После выполнения откройте подключение:
-- Host: localhost
-- Port: 5433
-- Database: planetarium_lab3
-- User: planetarium_owner
