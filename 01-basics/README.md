# 01 — Bases : Deployment, Service, scaling, self-healing

But : manipuler les objets fondamentaux de Kubernetes sur un workload sans GPU (nginx).

## Déployer

```bash
kubectl apply -f 01-basics/           # Deployment (3 replicas) + Service
kubectl get deploy,pods,svc -l app=web -o wide
```

## Exercice A — Scaling

```bash
kubectl scale deployment/web --replicas=5
kubectl get pods -l app=web -w        # observe les nouveaux pods apparaître (Ctrl-C pour sortir)
kubectl scale deployment/web --replicas=2
```

## Exercice B — Self-healing (le cœur de k8s)

```bash
kubectl get pods -l app=web
kubectl delete pod <un-nom-de-pod-web>    # tue un pod à la main
kubectl get pods -l app=web               # le Deployment en recrée un immédiatement
```
> Leçon : tu ne gères jamais des pods directement, tu déclares un **état désiré** (`replicas: N`)
> et le controller le maintient.

## Exercice C — Accéder au service

```bash
# ClusterIP interne : teste depuis un pod jetable
kubectl run tmp --rm -it --image=busybox --restart=Never -- wget -qO- http://web
# ou expose en local via port-forward
kubectl port-forward svc/web 8080:80      # puis: curl localhost:8080
```

## Exercice D — Rolling update

```bash
kubectl set image deployment/web nginx=nginx:1.27
kubectl rollout status deployment/web
kubectl rollout undo deployment/web       # rollback
```

## Nettoyer

```bash
kubectl delete -f 01-basics/
```
