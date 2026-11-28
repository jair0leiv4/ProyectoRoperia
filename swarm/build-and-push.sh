#!/usr/bin/env bash
# Construye las 5 imágenes y las sube a Docker Hub (hasta que lo haga el pipeline CI/CD).
# Requisitos: docker login hecho, y DOCKERHUB_USER en el .env.
# Uso (Git Bash): bash swarm/build-and-push.sh
# Ojo: construye para la arquitectura de TU equipo (x86_64). Usa instancias EC2 x86 (t3), no Graviton (t4g).
set -euo pipefail
cd "$(dirname "$0")/.."

[ -f .env ] || { echo "Falta el archivo .env"; exit 1; }
set -a; source <(sed 's/\r$//' .env); set +a
: "${DOCKERHUB_USER:?Agrega DOCKERHUB_USER=tu_usuario_dockerhub al .env}"
TAG="${TAG:-latest}"

for s in auth inventario movimientos bajas reportes; do
  img="$DOCKERHUB_USER/ropaclinica-$s-service:$TAG"
  echo ">> Construyendo $img"
  docker build -t "$img" "./$s-service"
  echo ">> Subiendo $img"
  docker push "$img"
done
echo ">> Listo. Imágenes publicadas en Docker Hub (usuario: $DOCKERHUB_USER)."
