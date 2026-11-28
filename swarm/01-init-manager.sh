#!/usr/bin/env bash
# Ejecutar en la instancia que será MANAGER.
# Uso: bash swarm/01-init-manager.sh [IP_PRIVADA_DEL_MANAGER]
set -euo pipefail

if [ -n "${1:-}" ]; then
  IP="$1"
else
  # IP privada de la instancia EC2 (metadatos IMDSv2)
  TOKEN=$(curl -fsS -X PUT "http://169.254.169.254/latest/api/token" -H "X-aws-ec2-metadata-token-ttl-seconds: 60")
  IP=$(curl -fsS -H "X-aws-ec2-metadata-token: $TOKEN" http://169.254.169.254/latest/meta-data/local-ipv4)
fi

echo ">> Iniciando Swarm con advertise-addr $IP"
docker swarm init --advertise-addr "$IP"

echo
echo ">> Comando para unir un WORKER (ejecútalo en la otra instancia):"
docker swarm join-token worker
echo
echo ">> Comando para unir otro MANAGER (opcional, alta disponibilidad):"
docker swarm join-token manager
