EXTENSION = credcheck
EXTVERSION = $(shell grep default_version $(EXTENSION).control | \
	       sed -e "s/default_version[[:space:]]*=[[:space:]]*'\([^']*\)'/\1/")

# Uncomment the following two lines to enable cracklib support, adapt the path
# to the cracklib dictionary following your distribution
#PG_CPPFLAGS = -DUSE_CRACKLIB '-DCRACKLIB_DICTPATH="/usr/lib/cracklib_dict"'
#SHLIB_LINK = -lcrack

PG_CPPFLAGS += -Wno-ignored-attributes -flto

MODULE_big = credcheck
OBJS = credcheck.o $(WIN32RES)
PGFILEDESC = "credcheck - postgresql credential checker"

DATA = $(wildcard updates/*--*.sql) sql/$(EXTENSION)--$(EXTVERSION).sql

REGRESS_OPTS  = --inputdir=test --load-extension=credcheck
TESTS = 01_username 02_password 03_rename 04_alter_pwd \
	05_reuse_history 06_reuse_interval 07_valid_until \
	08_first_login 09_plpgsql 09_su_nocheck 10_no_password_logging \
	11_max_auth_pgbouncer 12_role_changes 13_multibyte 14_history_xact \
	15_stats_access 16_reuse_privilege

REGRESS = $(patsubst test/sql/%.sql,%,$(TESTS))

# Greengage: set up the cluster before the upstream tests, run the
# Greengage-specific tests after them and restore the cluster at the end
REGRESS_OPTS += --init-file=test/init_file
TESTS := setup $(TESTS) gg_01_banned_role gg_02_coordinator_only gg_03_update \
	gg_04_multi_statement gg_05_superuser_nocheck \
	gg_06_password_history_access gg_07_lastlog_access \
	gg_08_password_logging_segments gg_09_lastlog gg_10_login_time \
	gg_11_encrypted_password teardown
# The version shipped with Greengage 6X, to update from it
DATA += sql/$(EXTENSION)--4.6.0.sql

PG_CONFIG = pg_config
PGXS := $(shell $(PG_CONFIG) --pgxs)

# pg_isolation_regress is installed for out-of-tree use since PostgreSQL 14
# only; distro packages for older majors (e.g. PGDG 12/13) do not ship it,
# so run the isolation test only where the tool exists.
PG_ISOLATION_REGRESS := $(dir $(PGXS))../../src/test/isolation/pg_isolation_regress
ifeq ($(shell test -x "$(PG_ISOLATION_REGRESS)" && echo yes),yes)
ISOLATION = history_concurrent history_serializable
ISOLATION_OPTS = --inputdir=test --load-extension=credcheck
endif

TAP_TESTS = 1

include $(PGXS)
