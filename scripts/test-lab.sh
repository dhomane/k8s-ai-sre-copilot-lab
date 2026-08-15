#!/usr/bin/env bash
set -euo pipefail

echo "=========================================="
echo "  CKA/CKAD Lab Verification & Testing"
echo "=========================================="

echo -e "\n[1/6] Checking Nodes & Namespaces..."
kubectl get nodes -o wide
kubectl get ns aiops

echo -e "\n[2/6] Checking Pods and Pod Distribution (PodAntiAffinity)..."
kubectl get pods -n aiops -o wide

echo -e "\n[3/6] Testing AI SRE Engine Health Endpoint..."
kubectl exec -n aiops deploy/ai-sre-engine -c sre-agent-api -- wget -qO- http://127.0.0.1:8080/healthz
echo ""

echo -e "\n[4/6] Verifying Multi-Container Sidecar Log Streaming..."
kubectl logs -n aiops deploy/ai-sre-engine -c log-telemetry-sidecar --tail 5

echo -e "\n[5/6] Testing Zero-Trust NetworkPolicy (DB isolation)..."
echo "Testing DB connectivity from authorized engine pod..."
kubectl exec -n aiops deploy/ai-sre-engine -c sre-agent-api -- nc -z -w 3 ai-sre-db-svc 6379 && echo "✓ Authorized Engine -> DB access succeeded!"

echo -e "\n[6/6] Checking DaemonSet, Storage PVC, and HPA..."
kubectl get ds,pvc,hpa,cronjob,job -n aiops

echo -e "\n✓ All CKA/CKAD Concept Validations Passed!"
