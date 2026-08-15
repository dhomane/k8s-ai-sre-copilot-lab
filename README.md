# 🤖 Kubernetes AI SRE Copilot & AIOps Lab

A lightweight, enterprise-pattern Kubernetes laboratory showcasing **AIOps & Incident Triage** while covering **100% of the core CKA & CKAD exam domains**.

[![Kubernetes](https://img.shields.io/badge/Kubernetes-v1.35+-326ce5?logo=kubernetes&logoColor=white)](https://kubernetes.io)
[![k3d](https://img.shields.io/badge/k3d-v5.9.0-FFC61C?logo=rancher&logoColor=black)](https://k3d.io)
[![CKA/CKAD Ready](https://img.shields.io/badge/Exam%20Ready-CKA%20%2F%20CKAD-blueviolet)](#cka--ckad-curriculum-mapping)
[![License](https://img.shields.io/badge/License-MIT-green)](LICENSE)

---

## 📑 Table of Contents
- [Architecture Overview](#-architecture-overview)
- [CKA / CKAD Curriculum Mapping](#-cka--ckad-curriculum-mapping)
- [Quickstart Guide](#-quickstart-guide)
- [Detailed Component Breakdown](#-detailed-component-breakdown)
- [Verification & Hands-On Testing](#-verification--hands-on-testing)
- [Troubleshooting (cgroups v1 vs v2)](#-troubleshooting-cgroups-v1-vs-v2)
- [Project Structure](#-project-structure)

---

## 🏛️ Architecture Overview

The lab simulates an autonomous **Kubernetes AI SRE Incident Triage Agent** that continuously analyzes telemetry, monitors alerts, and syncs cluster postmortems to an in-memory vector store.

```text
                               ┌───────────────────────────┐
                               │   Traefik Ingress Route   │
                               │        [ / -> 80 ]        │
                               └─────────────┬─────────────┘
                                             │
                                             ▼
                             ┌───────────────────────────────┐
                             │    ai-sre-engine-svc:80       │ (ClusterIP)
                             └───────────────┬───────────────┘
                                             │
                       ┌─────────────────────┴─────────────────────┐
                       ▼                                           ▼
         ┌───────────────────────────┐               ┌───────────────────────────┐
         │ Pod: ai-sre-engine-1      │               │ Pod: ai-sre-engine-2      │ (PodAntiAffinity)
         │ [Node: agent-1]           │               │ [Node: agent-2]           │
         │                           │               │                           │
         │ ┌───────────────────────┐ │               │ ┌───────────────────────┐ │
         │ │ Init: wait-for-db     │ │               │ │ Init: wait-for-db     │ │
         │ └───────────┬───────────┘ │               │ └───────────┬───────────┘ │
         │             ▼             │               │             ▼             │
         │ ┌───────────────────────┐ │               │ ┌───────────────────────┐ │
         │ │ sre-agent-api (8080)  │ │               │ │ sre-agent-api (8080)  │ │
         │ └───────────┬───────────┘ │               │ └───────────┬───────────┘ │
         │             │ (emptyDir)  │               │             │ (emptyDir)  │
         │             ▼             │               │             ▼             │
         │ ┌───────────────────────┐ │               │ ┌───────────────────────┐ │
         │ │ log-telemetry-sidecar │ │               │ │ log-telemetry-sidecar │ │
         │ └───────────────────────┘ │               │ └───────────────────────┘ │
         └─────────────┬─────────────┘               └─────────────┬─────────────┘
                       │                                           │
                       └─────────────────────┬─────────────────────┘
                                             │ (NetworkPolicy: Only Engine Allowed)
                                             ▼
                             ┌───────────────────────────────┐
                             │     ai-sre-db-svc:6379        │ (Headless Service)
                             └───────────────┬───────────────┘
                                             │
                                             ▼
                             ┌───────────────────────────────┐
                             │  StatefulSet: ai-sre-db-0     │
                             │  [PVC: db-data (local-path)]  │
                             └───────────────────────────────┘
```

---

## 🎯 CKA / CKAD Curriculum Mapping

| Kubernetes Primitive | Implementation in Lab | CKA / CKAD Objective |
|---|---|---|
| **Multi-Container Pod** | `ai-sre-engine` (Main API + `wait-for-db` InitContainer + `log-telemetry-sidecar`) | Multi-container design, Init containers, Sidecar pattern |
| **Shared Volume** | `emptyDir` filesystem shared between API and logging sidecar | Container storage & in-pod communication |
| **StatefulSet & PVC** | `ai-sre-db` with Headless Service (`clusterIP: None`) & dynamic `local-path` claim | Stateful applications, Headless services, VolumeClaimTemplates |
| **RBAC Security** | `ServiceAccount`, `ClusterRole` (least privilege), `ClusterRoleBinding` | Cluster authorization, API security, ServiceAccount impersonation |
| **ConfigMaps & Secrets** | `ai-sre-config` (prompts/rules), `ai-sre-secrets` (Opaque API keys) | Configuration injection via env vars & file volume mounts |
| **Downward API** | Injected `POD_NAME`, `NODE_NAME`, `POD_IP`, `POD_NAMESPACE` into container env | Pod metadata introspection |
| **Pod Scheduling** | `PodAntiAffinity` rules spreading engine pods across distinct agent nodes | Workload placement, high availability scheduling |
| **DaemonSets** | `ai-sre-node-collector` with control-plane tolerations deployed to all 4 nodes | Cluster-wide logging agents, node tolerations |
| **Batch Processing** | `Job` (`ai-sre-runbook-sync`) + `CronJob` (`ai-sre-nightly-eval` every 10m) | Batch workloads, cron schedules, restart policies |
| **Autoscaling (HPA)** | `HorizontalPodAutoscaler` scaling from 2 to 5 replicas based on CPU target | Metric-based autoscaling |
| **NetworkPolicy** | Zero-trust isolation allowing only `ai-sre-engine` pods to reach the database | Network security, ingress filtering, pod selectors |
| **Probes** | `startupProbe`, `livenessProbe`, `readinessProbe` on `/healthz` & `/ready` | Application health monitoring & recovery |

---

## 🚀 Quickstart Guide

### 1. Prerequisites
- `docker` (v20.10+ / v26+)
- `k3d` (v5.0+)
- `kubectl`

### 2. Create the k3d Multi-Node Cluster
```bash
./scripts/setup-cluster.sh
```

Or manually:
```bash
k3d cluster create dhomane --api-port 6443 --servers 1 --agents 3
```

### 3. Deploy the AI SRE Copilot Stack
```bash
./scripts/deploy.sh
```

Or apply the all-in-one manifest:
```bash
kubectl apply -f manifests/all-in-one.yaml
```

### 4. Open the AI SRE Dashboard
```bash
kubectl port-forward -n aiops svc/ai-sre-engine-svc 8080:80
```
Open [http://localhost:8080](http://localhost:8080) to view the live dashboard displaying container metadata and mounted runbooks.

---

## 🧪 Verification & Hands-On Testing

Run the automated verification suite:
```bash
./scripts/test-lab.sh
```

### Manual Exam Practice Drills:

#### 1. Check Multi-Node Pod Spread (PodAntiAffinity)
```bash
kubectl get pods -n aiops -o wide
```

#### 2. Verify Sidecar Log Streaming
```bash
kubectl logs -n aiops deploy/ai-sre-engine -c log-telemetry-sidecar -f
```

#### 3. Test RBAC Permissions
```bash
kubectl auth can-i get pods --as=system:serviceaccount:aiops:ai-sre-sa
# Output: yes

kubectl auth can-i delete pods --as=system:serviceaccount:aiops:ai-sre-sa
# Output: no
```

#### 4. Test Zero-Trust NetworkPolicy Isolation
```bash
# Authorized Engine -> DB (succeeds):
kubectl exec -n aiops deploy/ai-sre-engine -c sre-agent-api -- nc -z -w 3 ai-sre-db-svc 6379

# Unauthorized Pod -> DB (blocked / times out):
kubectl run netpol-test --rm -i --tty --image=busybox:1.36 -n aiops -- nc -z -w 3 ai-sre-db-svc 6379
```

---

## 🔧 Troubleshooting: Cgroups v1 vs v2

If cluster creation hangs on RHEL 8 / Oracle Linux 8 using Kubernetes v1.35+:
* **Root Cause:** Starting in K8s v1.35, `failCgroupV1=true` by default in kubelet.
* **Resolution:** See our in-depth guide in [docs/cgroups-v2-troubleshooting.md](docs/cgroups-v2-troubleshooting.md).

---

## 📁 Project Structure

```text
├── README.md                              # Main documentation & CKA/CKAD syllabus map
├── docs/
│   ├── architecture.md                    # In-depth architectural design
│   ├── cka-ckad-guide.md                  # Step-by-step CKA/CKAD concepts guide
│   └── cgroups-v2-troubleshooting.md      # Root cause & resolution for k8s 1.35+ cgroups
├── manifests/
│   ├── all-in-one.yaml                    # Single unified deployment manifest
│   ├── 00-namespace.yaml                  # Dedicated aiops namespace
│   ├── 01-resource-quotas.yaml            # LimitRange & ResourceQuotas
│   ├── 02-rbac.yaml                       # ServiceAccount, ClusterRole & Binding
│   ├── 03-config-secrets.yaml             # ConfigMap & Opaque Secrets
│   ├── 04-statefulset-db.yaml             # Vector DB StatefulSet & Headless Service
│   ├── 05-ai-sre-engine-deployment.yaml   # Multi-container Deployment + Probes
│   ├── 06-hpa.yaml                        # HorizontalPodAutoscaler
│   ├── 07-daemonset-collector.yaml        # Node Telemetry DaemonSet + Tolerations
│   ├── 08-batch-jobs.yaml                 # One-off Job & Scheduled CronJob
│   ├── 09-services-ingress.yaml           # ClusterIP Service & Traefik Ingress
│   └── 10-network-policy.yaml             # Zero-Trust Database NetworkPolicy
└── scripts/
    ├── setup-cluster.sh                   # Creates the 4-node k3d cluster
    ├── deploy.sh                          # Deploys and waits for rollout
    ├── test-lab.sh                        # Comprehensive test & verification suite
    └── teardown.sh                        # Cleans up all lab resources
```

---

## 📜 License
MIT License. Feel free to use this lab for studying, workshops, and interview preparation!
