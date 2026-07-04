# Principes Kubernetes / k3s

## 1. L'idée centrale : l'état désiré

Tu ne pilotes **jamais** des conteneurs à la main. Tu déclares un **état désiré** (YAML), et des
**controllers** en boucle font converger le réel vers cet état (*reconciliation loop*).

> Tu dis « je veux 3 replicas de nginx ». Si un pod meurt, le controller en recrée un. Tu ne fais rien.

## 2. Le plan de contrôle (control plane)

| Composant | Rôle |
|---|---|
| **kube-apiserver** | la porte d'entrée : toute action passe par l'API REST (kubectl parle à lui) |
| **etcd** (k3s: **SQLite** par défaut) | la base de données de l'état du cluster |
| **scheduler** | décide sur quel node placer chaque pod (ressources, contraintes) |
| **controller-manager** | les boucles de réconciliation (Deployment, ReplicaSet, Job…) |
| **kubelet** (sur chaque node) | lance et surveille les conteneurs via le container runtime |
| **container runtime** (**containerd** dans k3s) | exécute réellement les conteneurs |

**k3s** empaquette *tout ça dans un seul binaire* + containerd intégré → un cluster en 30 s.

## 3. Les objets que tu manipules

```
Pod            = 1+ conteneurs qui partagent réseau/stockage (la plus petite unité déployable)
ReplicaSet     = maintient N copies d'un Pod (géré automatiquement par le Deployment)
Deployment     = gère un ReplicaSet + rolling updates + rollback  (workload "sans état")
Service        = une IP/DNS stable qui load-balance vers un ensemble de Pods (via labels)
Namespace      = cloison logique (kube-system, default, …)
ConfigMap      = config non sensible          Secret = config sensible (tokens, clés)
Job / CronJob  = workload qui se termine / planifié
DaemonSet      = 1 Pod par node (ex: le device plugin GPU)
```

## 4. Labels & selectors (le liant)

Un **Service** ne connaît pas les Pods par leur nom : il cible tous ceux qui portent un **label**
(`app: web`). Même mécanisme pour les Deployments. C'est la colle de tout Kubernetes.

## 5. Réseau (l'essentiel)

- Chaque Pod a sa propre IP (réseau plat interne). En k3s : **Flannel** (CNI) + **CoreDNS**.
- Un **Service** `ClusterIP` = IP virtuelle stable interne. `NodePort`/`LoadBalancer` = exposition externe.
- k3s embarque **Traefik** comme Ingress controller (routage HTTP par host/chemin).

## 6. Ressources & scheduling

Un conteneur déclare `requests` (ce qu'il lui faut pour être schedulé) et `limits` (plafond).
Le **scheduler** place le Pod sur un node qui a assez de ressources libres. Une ressource peut
être du CPU, de la RAM… ou un **GPU** (`nvidia.com/gpu`, cf. `docs/03-gpu-scheduling.md`).

## 7. Pourquoi k3s pour apprendre (et pour le edge/homelab)

- **Vrai** Kubernetes (mêmes API, même kubectl) mais léger (~1 binaire, SQLite).
- Parfait pour un homelab / une VM / du edge. Pour la prod scalable → cloud managé (GKE, EKS, AKS)
  où le control plane et les node pools GPU sont gérés pour toi — mais les concepts sont **identiques**.
