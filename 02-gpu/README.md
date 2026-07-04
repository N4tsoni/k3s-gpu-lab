# 02 — Planifier des workloads GPU

But : comprendre comment Kubernetes réserve et expose le **RTX 5090**.

Rappel de la **règle d'or** (cf. README racine) : `runtimeClassName: nvidia` + `limits: nvidia.com/gpu: 1`.

## Exercice A — Un pod qui voit le GPU

```bash
kubectl apply -f 02-gpu/gpu-smi-pod.yaml
kubectl wait --for=condition=Ready pod/gpu-smi --timeout=120s
kubectl logs gpu-smi          # -> "GPU 0: NVIDIA GeForce RTX 5090 ..."
kubectl delete -f 02-gpu/gpu-smi-pod.yaml
```

## Exercice B — Un Job GPU (calcul qui se termine)

```bash
kubectl apply -f 02-gpu/gpu-job.yaml
kubectl wait --for=condition=complete job/gpu-burn-mini --timeout=180s
kubectl logs job/gpu-burn-mini
kubectl delete -f 02-gpu/gpu-job.yaml
```
> Un `Job` = workload qui tourne jusqu'à complétion (≠ Deployment qui tourne en continu).
> C'est la brique d'un **batch d'inférence** (le pattern Orpheam/Thoth).

## Exercice C — La contrainte "une seule carte" (le plus instructif)

```bash
kubectl apply -f 02-gpu/gpu-smi-pod.yaml         # pod 1 -> prend le GPU
kubectl apply -f 02-gpu/gpu-second-pending.yaml  # pod 2 -> demande aussi 1 GPU
kubectl get pods
kubectl describe pod gpu-second | grep -A3 Events   # -> "Insufficient nvidia.com/gpu"
```
Le pod 2 reste **`Pending`** : il n'y a qu'un GPU, déjà réservé. Libère puis observe :
```bash
kubectl delete pod gpu-smi        # libère le GPU
kubectl get pods                  # gpu-second passe de Pending -> Running
kubectl delete -f 02-gpu/gpu-second-pending.yaml
```
> Leçon : `nvidia.com/gpu` est une ressource **entière et exclusive**. Sur GKE tu ajouterais des
> **nodes GPU** (autoscaler) pour lancer plusieurs pods ; ici, 1 node = 1 carte.
