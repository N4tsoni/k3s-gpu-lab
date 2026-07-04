# 00 — Setup & vérifications

## A. Tu n'as pas encore de cluster ? Installe-le

Sur une machine Linux (VM, homelab, cloud) :

```bash
./install/install-k3s.sh        # k3s single-node
./install/install-gpu.sh        # (optionnel) support GPU NVIDIA — nvidia-smi doit déjà marcher
```
Puis, sur cette même machine, `kubectl` est prêt (`kubectl get nodes`).

## B. Tu as déjà un cluster : connecte kubectl

```bash
# depuis le node lui-même :
./scripts/connect.sh

# ou à distance (crée un .env depuis .env.example, ou passe les variables) :
K3S_HOST=<ip-du-node> K3S_USER=<user> ./scripts/connect.sh

source scripts/env.sh           # active kubectl + KUBECONFIG
```

## C. Vérifications

```bash
kubectl get nodes -o wide
kubectl get pods -A
kubectl get runtimeclass nvidia 2>/dev/null && echo "GPU: runtime OK"
kubectl get node -o jsonpath='{.items[0].status.allocatable.nvidia\.com/gpu}{"\n"}'   # -> 1 si GPU
```

## Ce qui a été installé

- **k3s** = distribution k8s légère (control-plane + agent + containerd, 1 binaire).
- **RuntimeClass `nvidia`** = route ces pods vers `nvidia-container-runtime`.
- **NVIDIA device plugin** (DaemonSet `kube-system`) = publie le GPU comme `nvidia.com/gpu`.

Tout vert → module `01-basics`. (Concepts : `docs/01-principes.md`.)
