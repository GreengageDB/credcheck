-- Before Postgres 10, which Greengage 6X is based on, ENCRYPTED PASSWORD is an
-- option of its own. It must be handled as PASSWORD is: saved in the password
-- history, refused when the password change is not allowed, given an
-- expiration date, and accepted as the forced password change.
-- start_ignore
DROP USER IF EXISTS credtest_enc;
DROP EXTENSION IF EXISTS credcheck CASCADE;
-- end_ignore
CREATE EXTENSION credcheck;
SELECT pg_password_history_reset();
SELECT current_user AS superuser \gset
-- start_ignore
\! sed -i -e '1i local all credtest_enc trust # credcheck test' -e '/ # credcheck test$/d' "$(psql -At -c 'SHOW hba_file' postgres)"
\! gpstop -u
-- end_ignore
SET credcheck.password_reuse_history = 2;
SET credcheck.password_change_first_login = on;
CREATE USER credtest_enc ENCRYPTED PASSWORD 'H8Hdre=S2';
RESET credcheck.password_change_first_login;
SELECT rolename, count(*) FROM pg_password_history GROUP BY rolename;
-- fail, the credential is in the history
ALTER USER credtest_enc ENCRYPTED PASSWORD 'H8Hdre=S2';
-- fail, the password change is not allowed
SET credcheck.disallow_change_password = on;
ALTER USER credtest_enc ENCRYPTED PASSWORD 'J8YuRe=6O';
RESET credcheck.disallow_change_password;
-- the expiration date must be set
SELECT rolvaliduntil IS NULL FROM pg_roles WHERE rolname = 'credtest_enc';
SET credcheck.password_valid_until = 30;
ALTER USER credtest_enc ENCRYPTED PASSWORD 'J8YuRe=6O';
RESET credcheck.password_valid_until;
SELECT rolvaliduntil IS NOT NULL FROM pg_roles WHERE rolname = 'credtest_enc';
SELECT rolename, count(*) FROM pg_password_history GROUP BY rolename;
RESET credcheck.password_reuse_history;
-- the password change at first login is still forced, and done this way
\c - credtest_enc
SELECT 1 AS before_password_change;
ALTER USER credtest_enc ENCRYPTED PASSWORD 'K9ZuTe=7P';
SELECT 1 AS after_password_change;
\c - :superuser
SELECT count(*) FROM pg_catalog.pg_db_role_setting JOIN pg_catalog.pg_roles ON oid = setrole WHERE rolname = 'credtest_enc';
-- start_ignore
\! sed -i '/ # credcheck test$/d' "$(psql -At -c 'SHOW hba_file' postgres)"
\! gpstop -u
-- end_ignore
DROP USER credtest_enc;
SELECT pg_password_history_reset();
DROP EXTENSION credcheck CASCADE;
