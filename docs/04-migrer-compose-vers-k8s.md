# Migrer un stack docker-compose vers k8s

Une méthode pour porter une stack applicative typique (front + backend + workers async + bus
d'événements + bases + inférence GPU) de `docker compose` vers k3s/k8s — **sans se faire piéger
par les points durs**. Générique : les archétypes ci-dessous se retrouvent dans la plupart des
projets.

---

## 1. La première question : quel type de workload ?

Avant d'écrire un YAML, classe **chaque** service de ton compose dans une de ces catégories. C'est
90 % de la migration.

| Catégorie | Objet k8s | Critère |
|---|---|---|
| **Stateless** (scale à N) | `Deployment` (+ HPA/KEDA) | aucun état local, tout externalisé (DB/cache/bus) |
| **Singleton** | `Deployment` 1 replica | un seul process autorisé (superviseur de queues, master) |
| **Tâche planifiée** | `CronJob` | cron, jamais >1 en parallèle |
| **Tâche one-shot** | `Job` / `initContainer` | migrations DB, seed, warmup |
| **Stateful** (données) | `StatefulSet` / **Operator** + PV | base de données, broker, object store |
| **Un pod par node** | `DaemonSet` | agents host : device plugin GPU, exporters, log shippers |
| **Inférence GPU** | `Deployment` + node pool GPU | réserve `nvidia.com/gpu`, nodeSelector |

> Piège classique : un service « qui a l'air stateless » mais qui garde un **cache/état en mémoire**
> (index, sessions locales). Il ne l'est pas — voir §5.

---

## 2. Stateless : Deployment + autoscaling

Le cas facile. Front statiques, API, workers async idempotents → `Deployment` + `Service`.

Pour l'autoscaling, deux moteurs :
- **HPA** sur CPU/mémoire/requêtes — bien pour du HTTP.
- **KEDA** sur une **métrique externe** (lag Kafka, longueur de queue Redis) — indispensable pour
  des **workers de traitement** : tu scales sur le *travail en attente*, pas sur le CPU.

```yaml
# ScaledObject KEDA : scale un worker sur le lag d'un topic Kafka
apiVersion: keda.sh/v1alpha1
kind: ScaledObject
metadata: { name: worker }
spec:
  scaleTargetRef: { name: worker-deploy }
  minReplicaCount: 1
  maxReplicaCount: 10          # ⚠️ borné par le nb de PARTITIONS du topic
  triggers:
    - type: kafka
      metadata: { bootstrapServers: kafka:9092, consumerGroup: workers, topic: jobs, lagThreshold: "50" }
```

**Règle d'or bus d'événements** : le parallélisme d'un consumer est **borné par le nombre de
partitions**. Scaler au-delà n'ajoute rien. Dimensionne tes topics en fonction du scale voulu.

---

## 3. Stateful : des Operators, pas des StatefulSet à la main

Faire tourner une base en prod dans k8s à la main (StatefulSet + PV nu) marche pour apprendre, mais
en vrai on utilise un **operator** (un controller qui connaît le cycle de vie de la DB : réplication,
failover, backup, upgrade).

| Service | Operator courant | Alternative managée |
|---|---|---|
| PostgreSQL | **CloudNativePG** | RDS / Cloud SQL |
| Kafka | **Strimzi** | MSK / Confluent / Redpanda |
| Redis | Redis Operator (OT/Spotahome) | ElastiCache / Memorystore |
| Object store S3 | **MinIO Operator** | S3 managé |
| Graph DB (Neo4j) | Helm chart officiel (StatefulSet) | AuraDB |
| Monitoring | **kube-prometheus-stack** + Loki/Tempo | Grafana Cloud |

**Comment choisir in-cluster vs managé ?**
- Va vers le **managé** quand un équivalent existe *et* que la donnée n'a pas de couplage exotique
  (Postgres est le candidat #1).
- Reste **in-cluster** quand : (a) usage purement interne où le managé coûte cher (Kafka),
  (b) une feature sans équivalent managé (ex. multi-tenant *une base par client* sur un moteur de
  graphe), (c) tu possèdes déjà le matériel (GPU).

---

## 4. GPU : node pool dédié + partage

1. Installer le **NVIDIA device plugin** (DaemonSet) → les nodes GPU exposent la ressource
   `nvidia.com/gpu`. (Voir [03-gpu-scheduling.md](03-gpu-scheduling.md).)
2. Les pods d'inférence la **réservent** :

```yaml
resources:
  limits: { nvidia.com/gpu: 1 }
nodeSelector: { gpu: "true" }     # ne schedule que sur les nodes GPU
```

3. **Plusieurs services sur un seul GPU** (ex. un modèle OCR + un modèle vision sur la même carte) :
   par défaut `nvidia.com/gpu: 1` = **1 pod exclusif** par GPU. Pour partager, activer le
   **time-slicing** (ou MPS) du device plugin — sinon un des deux pods reste `Pending`.

> Le GPU reste **pinné** à ses nodes. C'est le cas où « posséder la carte » (homelab) bat le cloud
> côté coût : un node GPU cloud se facture à l'heure, une carte possédée est déjà payée.

---

## 5. Les points durs (ce qui casse en vrai)

Une checklist des pièges à traiter **avant** de basculer — la plupart se corrigent encore sur la
stack compose, ce qui dérisque la migration.

1. **Volume partagé en écriture par N process** (un `storage/` monté par app + workers + cron).
   En k8s = PVC **RWX** (NFS/Longhorn) *ou* — mieux — **supprimer le partage** : logs→stdout,
   sessions→DB, fichiers→object store. Vise à éliminer la dépendance au filesystem partagé.

2. **WebSocket / connexions longues.** Un serveur WS ne se scale pas comme du HTTP : il faut
   (a) un **backend pub/sub** (Redis) pour propager entre replicas, et (b) du **sticky session** au
   niveau Ingress (`affinity: cookie`). Sinon → singleton.

3. **Migrations de schéma.** Souvent pas un service dans le compose. En k8s = **Job** (ou Helm hook
   `pre-upgrade`) avec `--force` et une garde anti-concurrence. Jamais dans l'`entrypoint` d'un pod
   qui scale.

4. **Cron / superviseur = singletons stricts.** Un scheduler ou un master de queues ne tourne
   **jamais à >1 replica**. Scheduler → `CronJob` ; superviseur → Deployment 1 replica.

5. **Config front en build-arg** (`VITE_*`, `REACT_APP_*` figés au build) → image immuable *par
   environnement*. Passe à une **runtime-config** (ConfigMap injectée au boot) pour un artefact
   unique multi-env.

6. **Reverse-proxy embarqué dans le pod front** (nginx du front qui proxifie `/api` vers un nom
   docker). Anti-pattern k8s : ce routage doit remonter dans l'**Ingress**.

7. **État en mémoire + mise à jour par événement.** Un service qui charge un **index en RAM** et le
   met à jour via un consumer : si N replicas partagent le **même consumer group**, chaque message
   ne va qu'à **un** replica → **divergence entre pods**. Solution : group-id **unique par pod**
   (broadcast) ou index partagé externe.

8. **Idempotence.** Avec `acks_late` / redélivraison at-least-once, k8s **préempte** et reschedule
   des pods librement. Tes tâches **doivent** être idempotentes.

9. **Secrets.** Arrête de rendre des `.env` à la main. Utilise un **secrets operator** (External
   Secrets / Vault Secret Operator) qui synchronise ton coffre → `Secret` k8s.

10. **TLS.** Remplace un certbot artisanal par **cert-manager** (émission/renouvellement auto).

---

## 6. Roadmap type (compose → k3s dev → k8s prod)

```mermaid
flowchart LR
  P0["Phase 0 — Prep (reste en compose)<br/>externalise le storage partagé<br/>fix état-en-mémoire<br/>runtime-config front<br/>Helm charts + secrets operator"]
  P1["Phase 1 — k3s DEV (1 VM/homelab GPU)<br/>operators (Strimzi/CNPG/MinIO…)<br/>device plugin GPU + time-slicing<br/>KEDA · Ingress · cert-manager"]
  P2["Phase 2 — k8s/k3s PROD<br/>HA multi-node · backups<br/>hybride: node GPU homelab rattaché<br/>CI: build/push → helm upgrade"]
  P0 --> P1 --> P2
```

**Pourquoi cet ordre :** la Phase 0 est du **refactor pur** sur ta stack actuelle — aucun cluster
requis, tu dérisques tout. La Phase 1 valide operators + GPU sur **un environnement jetable** avant
d'y toucher en prod. Le CI ne change qu'à la fin : l'étape `docker compose up` par SSH devient un
`helm upgrade`, le reste du pipeline (build/push d'images) est inchangé.

---

Voir aussi : [01-principes.md](01-principes.md) · [03-gpu-scheduling.md](03-gpu-scheduling.md) ·
modules [`04-keda/`](../04-keda) et [`03-vllm/`](../03-vllm) pour les manifests.
