# k3s-gpu-lab

Un lab **pratique** pour apprendre Kubernetes avec [k3s](https://k3s.io) — des bases (Deployment,
Service, self-healing) jusqu'au **scheduling de workloads GPU** et à l'inférence LLM (vLLM), avec
des **notes de principes** et des manifests prêts à `kubectl apply`.

> Pensé comme un tremplin : les gestes appris ici se transposent tels quels sur un cloud managé
> (GKE / EKS / AKS) et leurs node pools GPU.

## Pourquoi ce lab

- **Reproductible** : scripts d'install (k3s + GPU) qui marchent sur n'importe quelle VM Linux.
- **Progressif** : 4 modules numérotés, chacun avec son README et ses manifests.
- **Vrai GPU** : montre comment Kubernetes réserve et expose une carte NVIDIA (`nvidia.com/gpu`).
- **Sans secret** : le défaut tourne sans token ; rien de sensible n'est committé.

## Prérequis

- Une machine **Linux** (VM, homelab ou cloud) pour le node k3s.
- Pour le track GPU : une **carte NVIDIA** avec driver fonctionnel (`nvidia-smi` OK sur l'hôte).
- `curl`, `git`. Le reste (`kubectl`, k3s) est installé par les scripts.

## Quickstart

```bash
git clone https://github.com/N4tsoni/k3s-gpu-lab.git
cd k3s-gpu-lab

# 1) Installer un cluster (sur la machine node)
./install/install-k3s.sh
./install/install-gpu.sh        # optionnel : support GPU NVIDIA

# 2) Connecter kubectl (sur le node, ou à distance via .env)
./scripts/connect.sh
source scripts/env.sh

# 3) Jouer
kubectl get nodes
kubectl apply -f 01-basics/
```

Pilotage d'un node **distant** depuis ton poste : copie `.env.example` → `.env`, renseigne
`K3S_HOST` / `K3S_USER`, puis `./scripts/connect.sh`.

## Parcours

| # | Module | Tu apprends |
|---|---|---|
| 00 | [`00-setup`](00-setup/) | installer / connecter le cluster, vérifier le GPU |
| 01 | [`01-basics`](01-basics/) | Deployment, Service, scaling, self-healing, rolling update |
| 02 | [`02-gpu`](02-gpu/) | planifier un pod GPU, la ressource `nvidia.com/gpu`, le `Pending` |
| 03 | [`03-vllm`](03-vllm/) | servir un LLM (vLLM) en tant que workload k8s |
| 04 | [`04-keda`](04-keda/) | autoscaling événementiel & scale-to-zero (avancé) |

## Notes / principes

- [`docs/01-principes.md`](docs/01-principes.md) — architecture, control plane, objets, l'état désiré.
- [`docs/02-kubectl-cheatsheet.md`](docs/02-kubectl-cheatsheet.md) — les commandes qui comptent.
- [`docs/03-gpu-scheduling.md`](docs/03-gpu-scheduling.md) — comment le GPU marche dans k8s.

## La règle d'or GPU

Pour qu'un pod utilise le GPU, **deux** lignes suffisent (et sont obligatoires) :

```yaml
spec:
  runtimeClassName: nvidia        # 1) runtime NVIDIA (accès au driver)
  containers:
  - resources:
      limits:
        nvidia.com/gpu: 1         # 2) réserve 1 GPU (ressource entière et exclusive)
```

## Structure

```
install/   install-k3s.sh · install-gpu.sh · nvidia-gpu.yaml   (déploiement du cluster)
scripts/   connect.sh · env.sh                                  (accès kubectl)
docs/      principes · cheatsheet · gpu-scheduling              (notes)
00..04/    les modules (README + manifests)
Makefile   raccourcis (make help)
```

## Nettoyer

```bash
make clean                    # supprime les workloads du lab
/usr/local/bin/k3s-uninstall.sh   # désinstalle entièrement k3s (sur le node)
```

## Licence

[MIT](LICENSE).
