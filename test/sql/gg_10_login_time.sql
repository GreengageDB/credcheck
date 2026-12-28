-- The login time restrictions are checked upstream by a TAP test only, so
-- check here how they work on Greengage: the logins are refused by the
-- coordinator, a session opened before goes on and still gets its connections
-- to segments and its entry db QE, and the whitelisted role, which the
-- management utilities are run as, isn't refused.
-- start_ignore
DROP TABLE IF EXISTS lt_seg;
DROP USER IF EXISTS credtest_lt;
-- end_ignore
CREATE USER credtest_lt;
CREATE TABLE lt_seg AS SELECT i FROM generate_series(1, 10) i DISTRIBUTED BY (i);
GRANT SELECT ON lt_seg TO credtest_lt;
SELECT current_user AS superuser \gset
-- gpconfig quotes the value itself
-- start_ignore
\! sed -i -e '1i local all credtest_lt trust # credcheck test' -e '/ # credcheck test$/d' "$(psql -At -c 'SHOW hba_file' postgres)"
\! gpconfig -c credcheck.whitelist_login_time -v "$(psql -At -c 'SELECT current_user' postgres)"
\! gpstop -u
-- end_ignore
\c - credtest_lt
-- Refuse the logins on all days
-- start_ignore
\! gpconfig -c credcheck.login_denied_days -v mon-sun
\! gpstop -u
\! for i in $(seq 100); do psql -X -U credtest_lt -d postgres -c 'SELECT 1' >/dev/null 2>&1 || break; sleep 0.1; done
-- end_ignore
\! psql -X -At -U credtest_lt -d postgres -c "SELECT 'not whitelisted'"
-- Any role can ask for a utility-mode connection, so it is refused as well.
-- The option is gp_session_role on Greengage 6 and gp_role on Greengage 7.
\! PGOPTIONS="-c $(psql -X -At -d postgres -c "SELECT CASE WHEN current_setting('server_version_num')::int < 120000 THEN 'gp_session_role' ELSE 'gp_role' END")=utility" psql -X -At -U credtest_lt -d postgres -c "SELECT 'utility mode'"
\! psql -X -At -d postgres -c "SELECT 'whitelisted'"
-- The session opened before connects to segments and starts its entry db QE
-- only now
SELECT count(*) FROM lt_seg;
CREATE TEMP TABLE lt_entry AS SELECT relname FROM pg_class WHERE relname = 'lt_seg' DISTRIBUTED RANDOMLY;
SELECT * FROM lt_entry;
-- The temporary table of a closed session is dropped when its backend exits,
-- which can be after the role is dropped below, so drop it here.
DROP TABLE lt_entry;
-- start_ignore
\! gpconfig -r credcheck.login_denied_days
\! gpconfig -r credcheck.whitelist_login_time
\! sed -i '/ # credcheck test$/d' "$(psql -At -c 'SHOW hba_file' postgres)"
\! gpstop -u
-- end_ignore
\c - :superuser
DROP TABLE lt_seg;
DROP USER credtest_lt;
