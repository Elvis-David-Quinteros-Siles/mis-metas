#!/usr/bin/env bash
# RNF-08: la imagen arranca con una base vacía y responde en /actuator/health.
set -euo pipefail
imagen="$1"
id="mismetas-prueba-$$"
limpiar() {
  docker rm -f "$id-app" "$id-db" >/dev/null 2>&1 || true
  docker network rm "$id" >/dev/null 2>&1 || true
}
trap limpiar EXIT

clave="$(openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-256 |
  openssl pkcs8 -topk8 -nocrypt -outform DER | base64 | tr -d '\r\n')"

docker network create "$id" >/dev/null
docker run -d --name "$id-db" --network "$id" --tmpfs //var/lib/postgresql:rw \
  -e POSTGRES_DB=prueba -e POSTGRES_USER=prueba -e POSTGRES_PASSWORD=prueba \
  postgres:18.7-alpine >/dev/null
for _ in $(seq 60); do
  docker exec "$id-db" pg_isready -h 127.0.0.1 -U prueba -d prueba >/dev/null 2>&1 && break
  sleep 1
done
docker run -d --name "$id-app" --network "$id" -p 127.0.0.1::8080 \
  -e MISMETAS_DB_URL="jdbc:postgresql://$id-db:5432/prueba" \
  -e MISMETAS_DB_USER=prueba -e MISMETAS_DB_PASSWORD=prueba \
  -e MISMETAS_JWT_PRIVATE_KEY="$clave" "$imagen" >/dev/null
puerto="$(docker port "$id-app" 8080/tcp | head -1 | sed 's/.*://')"
for _ in $(seq 60); do
  if [ "$(curl -s "http://127.0.0.1:$puerto/actuator/health" || true)" = '{"status":"UP"}' ]; then
    echo "La imagen responde correctamente."
    exit 0
  fi
  sleep 1
done
echo "La imagen no respondió a tiempo." >&2
docker logs "$id-app" >&2
exit 1
