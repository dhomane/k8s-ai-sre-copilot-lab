#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MANIFEST_DIR="${SCRIPT_DIR}/../manifests"

echo "=== Deploying AI SRE Copilot Lab Manifests ==="
kubectl apply -f "${MANIFEST_DIR}/all-in-one.yaml"

echo "=== Waiting for StatefulSet DB rollout... ==="
kubectl rollout status statefulset/ai-sre-db -n aiops --timeout=60s

echo "=== Waiting for AI SRE Engine rollout... ==="
kubectl rollout status deployment/ai-sre-engine -n aiops --timeout=60s

echo "=== Waiting for DaemonSet rollout... ==="
kubectl rollout status daemonset/ai-sre-node-collector -n aiops --timeout=60s

echo "=== Deployment Succeeded! ==="
kubectl get all,pvc,ingress,netpol,hpa,cronjob -n aiops
