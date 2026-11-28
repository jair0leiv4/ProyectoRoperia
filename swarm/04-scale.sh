#!/usr/bin/env bash
# Cambia el número de réplicas de un servicio del stack (escala hacia arriba o abajo).
# Uso: bash swarm/04-scale.sh <servicio> <réplicas>
# Ej.: bash swarm/04-scale.sh inventario-service 4
set -euo pipefail
[ $# -eq 2 ] || { echo "Uso: bash swarm/04-scale.sh <servicio> <réplicas>"; echo "Ej.: bash swarm/04-scale.sh inventario-service 4"; exit 1; }
docker service scale "ropaclinica_$1=$2"
echo
docker service ps "ropaclinica_$1" --filter desired-state=running
