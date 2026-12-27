#!/usr/bin/env bash
# RNF-02: mide la imagen del servidor con una base temporal. No toca ninguna base existente.
# Uso, desde la raíz y con Java 25 en JAVA_HOME: backend/carga/medir.sh <imagen>
set -euo pipefail
imagen="$1"
aqui="$(cd "$(dirname "$0")" && pwd)"
id="mismetas-carga-$$"
limpiar() {
  docker rm -f "$id-app" "$id-db" >/dev/null 2>&1 || true
  docker network rm "$id" >/dev/null 2>&1 || true
}
trap limpiar EXIT

clave="$(openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-256 |
  openssl pkcs8 -topk8 -nocrypt -outform DER | base64 | tr -d '\r\n')"

docker network create "$id" >/dev/null
docker run -d --name "$id-db" --network "$id" --tmpfs //var/lib/postgresql:rw \
  -e POSTGRES_DB=carga -e POSTGRES_USER=carga -e POSTGRES_PASSWORD=carga \
  postgres:18.7-alpine >/dev/null
for _ in $(seq 60); do
  docker exec "$id-db" pg_isready -h 127.0.0.1 -U carga -d carga >/dev/null 2>&1 && break
  sleep 1
done
docker run -d --name "$id-app" --network "$id" -p 127.0.0.1::8080 --cpus 2 --memory 768m \
  -e MISMETAS_DB_URL="jdbc:postgresql://$id-db:5432/carga" \
  -e MISMETAS_DB_USER=carga -e MISMETAS_DB_PASSWORD=carga \
  -e MISMETAS_AI_PROVIDER=off -e MISMETAS_JWT_PRIVATE_KEY="$clave" "$imagen" >/dev/null
servidor="http://127.0.0.1:$(docker port "$id-app" 8080/tcp | head -1 | sed 's/.*://')"
for _ in $(seq 60); do
  [ "$(curl -s "$servidor/actuator/health" || true)" = '{"status":"UP"}' ] && break
  sleep 1
done

cd "$aqui"
"$JAVA_HOME/bin/java" Carga.java "$servidor" preparar || {
  docker logs --tail 40 "$id-app" >&2
  exit 1
}
# Un año de registros por meta, para medir con el volumen de una persona constante.
docker exec -i "$id-db" psql -q -U carga -d carga <<'SQL'
insert into check_ins (id, goal_id, user_id, local_date, status, revision)
select gen_random_uuid(), g.id, g.user_id, current_date - d, 'DONE',
       8 + row_number() over (partition by g.user_id order by d desc, g.id)
from goals g, generate_series(8, 365) d;
update users set sync_revision = 8 + 8 * 358;
analyze;
SQL
"$JAVA_HOME/bin/java" Carga.java "$servidor" medir
