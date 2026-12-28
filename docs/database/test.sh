#!/bin/sh
# Loads the draft schema into a throwaway Postgres container and runs its checks. Needs Docker.
set -e
cd "$(dirname "$0")"
name=roamwise-schema-test
docker rm -f "$name" >/dev/null 2>&1 || true
docker run -d --name "$name" -e POSTGRES_PASSWORD=test postgres:16-alpine >/dev/null
trap 'docker rm -f "$name" >/dev/null' EXIT
until docker exec "$name" pg_isready -h 127.0.0.1 -U postgres >/dev/null 2>&1; do sleep 1; done
cat supabase_stub.sql schema.sql schema_test.sql | docker exec -i "$name" psql -q -U postgres -v ON_ERROR_STOP=1
