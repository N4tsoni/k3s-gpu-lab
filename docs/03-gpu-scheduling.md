# GPU dans Kubernetes — comment ça marche

## La chaîne complète

```
Driver NVIDIA (hôte)                     nvidia-smi fonctionne sur la machine
   └─ NVIDIA Container Toolkit           permet aux conteneurs d'accéder au GPU
        └─ runtime "nvidia" (containerd) RuntimeClass "nvidia" pointe dessus
             └─ NVIDIA device plugin     DaemonSet qui publie `nvidia.com/gpu` au scheduler
                  └─ ton Pod             demande `limits: nvidia.com/gpu: 1`
```

Kubernetes **ne sait pas** parler à un GPU nativement. Le **device plugin** (un DaemonSet) découvre
les GPU de chaque node et les déclare comme **ressource étendue** `nvidia.com/gpu`. Le scheduler la
traite alors comme le CPU/RAM : il place le Pod là où il reste des GPU libres.

## La règle d'or (2 lignes dans chaque Pod GPU)

```yaml
spec:
  runtimeClassName: nvidia        # 1) le conteneur utilise le runtime NVIDIA (accès driver)
  containers:
  - resources:
      limits:
        nvidia.com/gpu: 1         # 2) réserve 1 GPU entier (ressource exclusive)
```

- Sans `runtimeClassName: nvidia` → pas de driver dans le conteneur → `nvidia-smi` échoue.
- Sans la limite → le scheduler ne réserve pas de carte → conflits / pas de GPU visible.

## Points clés à comprendre

- **Ressource entière et exclusive** : `nvidia.com/gpu: 1` réserve **toute** la carte. On ne demande
  pas « 0,5 GPU ». Un 2ᵉ Pod qui demande le GPU sur un cluster à 1 carte reste **`Pending`**
  (`Insufficient nvidia.com/gpu`). → c'est l'exercice du module `02-gpu`.
- **`requests` = `limits`** pour les GPU (pas d'over-commit possible).
- **Partage** (avancé) : *time-slicing* ou *MPS* permettent à plusieurs Pods de partager 1 carte,
  au prix de la config du device plugin. Hors périmètre du lab de base.

## Passer à l'échelle (le vrai monde)

- **Plusieurs Pods GPU** = plusieurs **nodes GPU**. Sur un cloud managé (GKE/EKS), un **cluster
  autoscaler** ajoute des nodes GPU à la demande (`min=0` → coût nul à l'inactivité, cf. KEDA/`04-keda`).
- Sur GKE, le driver + le device plugin sont **gérés** : tu ne poses que `runtimeClassName`/limites.
  Les gestes appris ici sont donc directement transposables.

## Debug GPU

```bash
kubectl -n kube-system logs -l name=nvidia-device-plugin-ds        # le plugin a-t-il vu le GPU ?
kubectl get node -o jsonpath='{.items[0].status.allocatable.nvidia\.com/gpu}'   # capacité
kubectl describe pod <pod-gpu> | grep -A5 Events                   # "Insufficient nvidia.com/gpu" ?
kubectl run gpu-check --rm -it --restart=Never \
  --overrides='{"spec":{"runtimeClassName":"nvidia"}}' \
  --image=nvcr.io/nvidia/cuda:13.0.1-base-ubuntu24.04 \
  --limits=nvidia.com/gpu=1 -- nvidia-smi -L
```
