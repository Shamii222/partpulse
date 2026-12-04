Local check of the SQL without Supabase (plain PostgreSQL 15/16):

    createdb pp
    psql -d pp -f supabase/tests/00_local_supabase_stub.sql
    for f in supabase/migrations/*.sql; do psql -d pp -v ON_ERROR_STOP=1 -f $f; done
    psql -d pp -f supabase/tests/01_business_rules.sql

Every ERROR printed by 01_business_rules.sql is an expected rejection
(PROFILE_INCOMPLETE, VENDOR_NOT_LIVE, ALREADY_BID, INSUFFICIENT_TOKENS, FIELD_LOCKED, ...).
Do NOT run the stub file on the real Supabase project.
