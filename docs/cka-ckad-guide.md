# Complete CKA & CKAD Hands-On Concept Guide

This document explains every single **CKA** (Certified Kubernetes Administrator) and **CKAD** (Certified Kubernetes Application Developer) exam concept embedded in this laboratory.

---

## Concept Index & Verification

### 1. Multi-Container Pods (CKAD 20% / CKA 15%)
* **Manifest:** `manifests/05-ai-sre-engine-deployment.yaml`
* **Patterns Used:**
  * **Init Containers:** `wait-for-db` pauses container bootstrap until downstream vector store TCP connection succeeds.
  * **Sidecar Container:** `log-telemetry-sidecar` consumes application telemetry via shared `emptyDir` filesystem mount `/var/log/ai-sre`.
* **Exam Practice Command:**
  ```bash
  # View sidecar container logs specifically
  kubectl logs -n aiops deploy/ai-sre-engine -c log-telemetry-sidecar
  ```

---

### 2. Pod Scheduling, Anti-Affinity & Tolerations (CKA 20%)
* **Manifests:** `05-ai-sre-engine-deployment.yaml`, `07-daemonset-collector.yaml`
* **Patterns Used:**
  * **PodAntiAffinity:** Enforces spreading engine replicas across unique nodes using `topologyKey: kubernetes.io/hostname`.
  * **Tolerations:** DaemonSet includes toleration for `node-role.kubernetes.io/control-plane:NoSchedule` to guarantee node coverage on control planes.
* **Exam Practice Command:**
  ```bash
  kubectl get pods -n aiops -o wide --selector=app=ai-sre-engine
  # Observe that replicas run on distinct agent nodes
  ```

---

### 3. StatefulSets, Headless Services & Storage (CKA 10% / CKAD 15%)
* **Manifest:** `manifests/04-statefulset-db.yaml`
* **Patterns Used:**
  * **Headless Service:** `clusterIP: None` allows direct DNS resolution to stateful replica pod `ai-sre-db-0.ai-sre-db-svc.aiops.svc.cluster.local`.
  * **VolumeClaimTemplates:** Dynamically provisions 256Mi PVC with `local-path` StorageClass.
* **Exam Practice Command:**
  ```bash
  kubectl get pvc,pv -n aiops
  kubectl describe statefulset ai-sre-db -n aiops
  ```

---

### 4. RBAC, ServiceAccounts & API Permissions (CKA 15% / CKAD 20%)
* **Manifest:** `manifests/02-rbac.yaml`
* **Patterns Used:**
  * Dedicated `ServiceAccount: ai-sre-sa`.
  * `ClusterRole` with explicit resource verbs (`["get", "list", "watch"]` on `pods`, `events`, `nodes`).
  * `ClusterRoleBinding` associating SA to Role.
* **Exam Practice Command:**
  ```bash
  # Test auth as the ServiceAccount
  kubectl auth can-i list pods --as=system:serviceaccount:aiops:ai-sre-sa
  # Output: yes
  kubectl auth can-i delete pods --as=system:serviceaccount:aiops:ai-sre-sa
  # Output: no
  ```

---

### 5. ConfigMaps, Secrets & Downward API (CKAD 20%)
* **Manifests:** `03-config-secrets.yaml`, `05-ai-sre-engine-deployment.yaml`
* **Patterns Used:**
  * **Env from ConfigMap/Secret:** Injects runtime variables (`LLM_MODEL`, `AI_API_KEY`).
  * **Volume Mounts:** Mounts `alert_rules.json` as a read-only configuration directory at `/etc/ai-sre`.
  * **Downward API:** Injects `spec.nodeName`, `metadata.name`, and `status.podIP` directly into container environment.
* **Exam Practice Command:**
  ```bash
  kubectl exec -n aiops deploy/ai-sre-engine -c sre-agent-api -- env | grep -E 'POD_|NODE_|LLM_'
  ```

---

### 6. Zero-Trust Network Policies (CKA 20% / CKAD 20%)
* **Manifest:** `manifests/10-network-policy.yaml`
* **Patterns Used:**
  * Limits ingress traffic to `app: ai-sre-db` strictly from pods matching `app: ai-sre-engine` on port `6379`.
* **Exam Practice Command:**
  ```bash
  # Attempt connection from authorized engine (succeeds)
  kubectl exec -n aiops deploy/ai-sre-engine -c sre-agent-api -- nc -z -w 3 ai-sre-db-svc 6379
  
  # Attempt connection from an unauthorized pod (times out)
  kubectl run netpol-test --rm -i --tty --image=busybox:1.36 -n aiops -- nc -z -w 3 ai-sre-db-svc 6379
  ```

---

### 7. Probes & Health Lifecycle (CKAD 20%)
* **Manifest:** `05-ai-sre-engine-deployment.yaml`
* **Patterns Used:**
  * **StartupProbe:** Protects slow initial startup (`failureThreshold: 10`).
  * **LivenessProbe:** Restarts unhealthy container if `/healthz` fails.
  * **ReadinessProbe:** Removes container from endpoint routing if `/ready` fails.

---

### 8. Autoscaling (HPA) & Quotas (CKA / CKAD)
* **Manifests:** `01-resource-quotas.yaml`, `06-hpa.yaml`
* **Patterns Used:**
  * `LimitRange` sets default requests/limits.
  * `ResourceQuota` caps namespace CPU/Memory/Pod counts.
  * `HorizontalPodAutoscaler` dynamically scales engine pods between 2 and 5 replicas based on 75% average CPU utilization.
