-- credcheck extension for PostgreSQL
-- Copyright (c) 2024-2026 HexaCluster Corp - All rights reserved.

-- Nothing to do, only library change

-- Greengage: the password history and the banned roles are kept on the
-- coordinator only, the 4.6.0 installation script didn't mark these functions
ALTER FUNCTION pg_password_history() EXECUTE ON MASTER;
ALTER FUNCTION pg_banned_role() EXECUTE ON MASTER;

REVOKE ALL ON FUNCTION pg_banned_role() FROM PUBLIC;
REVOKE ALL ON pg_banned_role FROM PUBLIC;
-- Greengage: pg_read_all_stats appeared in Postgres 10
DO $$ BEGIN
    IF setting::int >= 100000 FROM pg_settings WHERE name = 'server_version_num' THEN
        GRANT SELECT ON pg_banned_role TO pg_read_all_stats;
    END IF;
END; $$;

