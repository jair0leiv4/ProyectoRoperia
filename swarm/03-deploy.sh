#!/usr/bin/env bash
# Ejecutar en el MANAGER, desde cualquier carpeta del repo clonado.
# Uso: bash swarm/03-deploy.sh
set -euo pipefail
cd "$(dirname "$0")/.."

[ -f .env ] || { echo "Falta el archivo .env (copia .env.example y completa los valores)"; exit 1; }
set -a; source <(sed 's/\r$//' .env); set +a
: "${DOCKERHUB_USER:?Agrega DOCKERHUB_USER=tu_usuario_dockerhub al .env}"
export TAG="${TAG:-latest}"

docker info --format '{{.Swarm.ControlAvailable}}' | grep -q true \
  || { echo "Este nodo no es manager del Swarm. Ejecuta antes: bash swarm/01-init-manager.sh"; exit 1; }

docker stack deploy --with-registry-auth -c docker-compose.swarm.yml ropaclinica
echo
docker stack services ropaclinica
echo
echo ">> Revisa el estado con: docker stack ps ropaclinica"
