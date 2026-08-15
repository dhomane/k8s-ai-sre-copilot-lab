# Architecture: AI SRE Copilot & Incident Triage Lab

The **AI SRE Copilot** represents a modern AIOps cluster observability and incident remediation stack designed to demonstrate practical Kubernetes primitives in an authentic real-world pattern.

---

## Architectural Topology

```text
                               ┌───────────────────────────┐
                               │   Traefik Ingress Route   │ (Ingress Controller)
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
         │ Pod: ai-sre-engine-xxx    │               │ Pod: ai-sre-engine-yyy    │ (PodAntiAffinity)
         │ [On: agent-1]             │               │ [On: agent-2]             │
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
                             │  [On: agent-0]                │
                             │  PVC: db-data (local-path)    │
                             └───────────────────────────────┘

       ─────────────────────────────────────────────────────────────────────────────
       BACKGROUND / CLUSTER-WIDE COMPONENTS:
       
       ┌───────────────────────────────────────────────────────────────────────────┐
       │ DaemonSet: ai-sre-node-collector (Runs on all 4 nodes incl. control-plane)│
       └───────────────────────────────────────────────────────────────────────────┘
       
       ┌───────────────────────────────────────────────────────────────────────────┐
       │ Job: ai-sre-runbook-sync (One-off vector DB initial population)          │
       │ CronJob: ai-sre-nightly-eval (Periodic cluster health synthesis)         │
       └───────────────────────────────────────────────────────────────────────────┘
```

---

## Component Details

### 1. AI SRE Engine (`Deployment`)
* **Role:** Serves the web-based incident dashboard and runs continuous health evaluations.
* **Multi-Container Architecture:**
  * **`wait-for-db` (InitContainer):** Uses `busybox` to probe the headless DB port `6379` until online before launching the main server.
  * **`sre-agent-api` (Main Container):** Lightweight Python HTTP service providing `/healthz` / `/ready` endpoints, rendering the status dashboard, and logging heartbeat telemetry.
  * **`log-telemetry-sidecar` (Sidecar):** Tails and streams the `/var/log/ai-sre/heartbeat.log` file from the shared `emptyDir` volume.

### 2. Vector Memory & Incident Store (`StatefulSet`)
* **Role:** Simulates the vector memory database storing historical postmortems, alert signatures, and cluster runbooks.
* **Storage:** Dynamic PersistentVolumeClaim backed by K3s `local-path` storage class.
* **Security:** Runs with non-root security context (`UID: 999`, `fsGroup: 999`).

### 3. Node Telemetry Exporter (`DaemonSet`)
* **Role:** Collects node-level signals across every node in the cluster.
* **Scheduling:** Configured with tolerations for `node-role.kubernetes.io/control-plane` to schedule on both server and agent nodes.

### 4. Scheduled Audits & Batch Sync (`Job` & `CronJob`)
* **Job (`ai-sre-runbook-sync`):** One-off bootstrap task that syncs operational runbooks.
* **CronJob (`ai-sre-nightly-eval`):** Recurring cron trigger for cluster health analysis.
