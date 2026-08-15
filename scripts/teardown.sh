#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
MANIFEST_DIR="${SCRIPT_DIR}/../manifests"

echo "=== Deleting AI SRE Copilot Resources ==="
kubectl delete -f "${MANIFEST_DIR}/all-in-one.yaml" --ignore-not-found

echo "=== Namespace and resources removed ==="
