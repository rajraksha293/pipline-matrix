-- Flyway doesn't need to run this as seed.sh handles the inserts.
-- This file is required because docker-compose mounts db/seeds to docker-entrypoint-initdb.d
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";