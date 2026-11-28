#!/usr/bin/env bash
# Ejecutar en cada instancia que se una al clúster (worker o manager).
# Uso: bash swarm/02-join-node.sh <IP_PRIVADA_MANAGER> <TOKEN>
# El TOKEN lo entrega 01-init-manager.sh (o: docker swarm join-token worker|manager)
set -euo pipefail
[ $# -eq 2 ] || { echo "Uso: bash swarm/02-join-node.sh <IP_PRIVADA_MANAGER> <TOKEN>"; exit 1; }
docker swarm join --token "$2" "$1:2377"
echo ">> Listo. En el manager verifica con: docker node ls"
