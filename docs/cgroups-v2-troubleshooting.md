# Troubleshooting: k3d Cluster Creation Stuck on RHEL 8 / Oracle Linux 8

## Problem Summary

When running:
```bash
k3d cluster create dhomane --api-port 6443 --servers 1 --agents 3
```
on an Oracle Linux 8 / RHEL 8 host with `k3d v5.9.0` (which pulls `rancher/k3s:v1.35.5-k3s1`), the creation hangs indefinitely after outputting:
```text
INFO[0029] Starting agents...
INFO[0029] Starting node 'k3d-dhomane-agent-1'
INFO[0029] Starting node 'k3d-dhomane-agent-0'
INFO[0029] Starting node 'k3d-dhomane-agent-2'
```

---

## Root Cause Analysis

Inspecting the control-plane container logs (`docker logs k3d-dhomane-server-0`):
```text
Error: failed to validate kubelet configuration, error: kubelet is configured to not run on a host using cgroup v1. cgroup v1 support is unsupported and will be removed in a future release, path: &TypeMeta{Kind:,APIVersion:,}
time="2026-08-15T15:07:28Z" level=error msg="Shutdown request received: \"kubelet exited: failed to validate kubelet configuration, error: kubelet is configured to not run on a host using cgroup v1...\""
The connection to the server 127.0.0.1:6443 was refused - did you specify the right host or port?
```

### Why Did This Happen?
1. **Upstream Kubernetes v1.35+ Change:**
   Starting with Kubernetes v1.35, the `failCgroupV1` kubelet parameter defaults to `true`. Kubelet actively refuses to start if the host operating system is mounted with legacy cgroup v1.
2. **Oracle Linux 8 / RHEL 8 Defaults:**
   Enterprise Linux 8 defaults to cgroup v1 (`tmpfs` mounted on `/sys/fs/cgroup/`).
3. **Cascading Failure:**
   When the kubelet crashes on startup, the API server and K3s runtime initiate shutdown, causing the API port `6443` to close. `k3d` sits in a polling retry loop waiting for the control plane to respond.

---

## Resolution

### Method 1: Enable cgroup v2 on the Host (Recommended Permanent Fix)
Oracle Linux 8 / RHEL 8 natively supports cgroup v2; it simply requires the kernel boot parameter.

1. Check current cgroup version:
   ```bash
   stat -fc %T /sys/fs/cgroup/
   # Returns 'tmpfs' if cgroup v1
   ```
2. Enable unified hierarchy across all kernels:
   ```bash
   grubby --update-kernel=ALL --args="systemd.unified_cgroup_hierarchy=1"
   ```
3. Reboot:
   ```bash
   reboot
   ```
4. Verify after boot:
   ```bash
   stat -fc %T /sys/fs/cgroup/
   # Returns: cgroup2fs
   docker info --format 'Docker Cgroup Version: {{.CgroupVersion}}'
   # Returns: 2
   ```

### Method 2: Override `failCgroupV1` in Kubelet (Without Reboot)
If you cannot reboot or upgrade your host to cgroup v2, pass the bypass argument:
```bash
k3d cluster create dhomane --api-port 6443 --servers 1 --agents 3 \
  --k3s-arg "--kubelet-arg=fail-cgroupv1=false@server:*" \
  --k3s-arg "--kubelet-arg=fail-cgroupv1=false@agent:*"
```

### Method 3: Pin Older K3s Image (< v1.35)
```bash
k3d cluster create dhomane --api-port 6443 --servers 1 --agents 3 \
  --image rancher/k3s:v1.34.4-k3s1
```
