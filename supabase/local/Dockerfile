# Postgres 17 + pgTAP untuk menguji migrasi tanpa Supabase cloud.
FROM postgres:17
RUN apt-get update \
 && apt-get install -y --no-install-recommends postgresql-17-pgtap \
 && rm -rf /var/lib/apt/lists/*
