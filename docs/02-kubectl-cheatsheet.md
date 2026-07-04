# kubectl — cheatsheet

> `kubectl <verbe> <type> <nom>`. Types courants : `pod` `deploy` `svc` `job` `ns` `node` `secret`.

## Observer

```bash
kubectl get nodes -o wide
kubectl get pods -A                     # -A = tous les namespaces
kubectl get deploy,svc,pods -l app=web  # filtre par label
kubectl get pod <nom> -o yaml           # le manifest complet
kubectl describe pod <nom>              # events + détails (debug #1)
kubectl get events --sort-by=.lastTimestamp
kubectl top nodes ; kubectl top pods    # usage CPU/RAM (si metrics-server)
```

## Déployer / modifier

```bash
kubectl apply -f fichier.yaml           # crée ou met à jour (déclaratif)
kubectl apply -f dossier/               # tout un dossier
kubectl delete -f fichier.yaml
kubectl scale deploy/web --replicas=5
kubectl set image deploy/web nginx=nginx:1.29
kubectl rollout status deploy/web
kubectl rollout undo deploy/web         # rollback
kubectl edit deploy/web                 # édition live
```

## Debug / exécuter

```bash
kubectl logs <pod>                      # -f pour suivre, --previous pour le conteneur crashé
kubectl logs -l app=web --tail=50       # par label
kubectl exec -it <pod> -- bash          # shell dans le conteneur
kubectl run tmp --rm -it --image=busybox --restart=Never -- sh   # pod jetable
kubectl port-forward svc/web 8080:80    # expose un service en local
kubectl cp <pod>:/chemin ./local        # copier des fichiers
```

## Namespaces & contexte

```bash
kubectl get ns
kubectl -n kube-system get pods
kubectl config get-contexts
kubectl config set-context --current --namespace=dev
```

## Secrets & config

```bash
kubectl create secret generic mysecret --from-literal=key=value
kubectl create configmap myconf --from-file=./config/
kubectl get secret mysecret -o jsonpath='{.data.key}' | base64 -d
```

## GPU

```bash
kubectl get node -o jsonpath='{.items[0].status.allocatable.nvidia\.com/gpu}'
kubectl get runtimeclass
```

## Astuces

```bash
alias k=kubectl
kubectl <cmd> --dry-run=client -o yaml   # génère un manifest sans l'appliquer
kubectl explain deployment.spec.replicas # doc intégrée d'un champ
kubectl api-resources                    # tous les types dispo
```
