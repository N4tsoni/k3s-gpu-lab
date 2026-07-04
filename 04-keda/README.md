# 04 — KEDA & scale-to-zero (avancé)

But : autoscaling **événementiel**, dont le vrai **scale-to-zero** (0 replica quand aucun trafic),
brique clé de l'archi Orpheam (Ariane par org, vLLM Thoth déclenché par lag Kafka).

> Rappel : le HPA classique ne descend jamais sous 1 replica. **KEDA** le permet (`minReplicaCount: 0`).

## Installer KEDA (via manifest, sans Helm)

```bash
kubectl apply --server-side -f https://github.com/kedacore/keda/releases/latest/download/keda-2.17.0.yaml
kubectl -n keda get pods        # keda-operator + metrics-apiserver Running
```
(Vérifie la dernière version sur https://github.com/kedacore/keda/releases si besoin.)

## Exercice — scale-to-zero d'un Deployment web

1. Déploie `01-basics` (nginx) puis passe-le à 0 par défaut et pilote-le par un `ScaledObject`.
2. Trigger simple pour débuter : **cron** (monte à 1 sur une plage horaire) ou **prometheus**
   (si tu ajoutes un métrique HTTP). Exemple cron :

```yaml
apiVersion: keda.sh/v1alpha1
kind: ScaledObject
metadata:
  name: web-scaler
spec:
  scaleTargetRef:
    name: web
  minReplicaCount: 0
  maxReplicaCount: 3
  triggers:
  - type: cron
    metadata:
      timezone: Europe/Paris
      start: 0 8 * * *      # remonte à 1 à 8h
      end:   0 20 * * *     # redescend à 0 à 20h
      desiredReplicas: "1"
```

3. Observe : hors plage → `web` à **0 pod**. Une "demande" (ici l'heure) → remonte. C'est le
   **cold-start** que tu paieras sur GKE au premier hit d'un node GPU scale-to-zero.

## Transposition Orpheam (plus tard, sur GKE)

- **vLLM Thoth** : `ScaledObject` trigger **Kafka lag** → 0 pod GPU quand la file est vide,
  le node GPU (autoscaler `min=0`) disparaît → coût nul à l'inactivité.
- **Ariane par org** : trigger HTTP → 1 Deployment par tenant, scale-to-zero par org.

C'est le contenu de ta note `2-Learning/04-Kubernetes/04-autoscaling-gpu.md`, mais **manipulé pour de vrai** ici.
