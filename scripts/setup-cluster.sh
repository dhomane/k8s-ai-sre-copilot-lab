#!/usr/bin/env bash
set -euo pipefail

CLUSTER_NAME="dhomane"
API_PORT="6443"
SERVERS="1"
AGENTS="3"

echo "=== [1/2] Creating k3d cluster: ${CLUSTER_NAME} ==="
k3d cluster create "${CLUSTER_NAME}" \
  --api-port "${API_PORT}" \
  --servers "${SERVERS}" \
  --agents "${AGENTS}"

echo "=== [2/2] Cluster ready! Exporting kubeconfig... ==="
mkdir -p ~/.kube
k3d kubeconfig get "${CLUSTER_NAME}" > ~/.kube/k3d-${CLUSTER_NAME}.yaml
echo "Kubeconfig written to ~/.kube/k3d-${CLUSTER_NAME}.yaml"
echo "Run: export KUBECONFIG=~/.kube/k3d-${CLUSTER_NAME}.yaml"
