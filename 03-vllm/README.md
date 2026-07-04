# 03 — Servir un LLM (vLLM) en tant que workload Kubernetes

But : faire tourner un **serveur d'inférence OpenAI-compatible** (vLLM) sur le GPU, **piloté par
Kubernetes**. C'est le pattern « modèle sur node GPU » que tu retrouveras à l'identique sur GKE.

Par défaut : un modèle **public et minuscule** (`Qwen/Qwen2.5-0.5B-Instruct`) → aucun token requis,
tourne sur n'importe quel GPU en quelques instants.

## Déployer

```bash
kubectl apply -f 03-vllm/vllm-deployment.yaml -f 03-vllm/vllm-service.yaml
kubectl get pods -l app=vllm -w        # attend Running + Ready (chargement du modèle)
kubectl logs -l app=vllm -f
```
> ⚠️ Une seule carte : libère les pods GPU du module 02 avant, sinon `Pending`.

## Tester l'API (OpenAI-compatible)

```bash
kubectl port-forward svc/vllm 8000:8000
# autre terminal :
curl -s http://localhost:8000/v1/models | jq
curl -s http://localhost:8000/v1/chat/completions \
  -H "Content-Type: application/json" \
  -d '{"model":"Qwen/Qwen2.5-0.5B-Instruct","messages":[{"role":"user","content":"Dis bonjour en une phrase."}]}' | jq
```

## Aller plus loin — gros modèle (gated) + auth

1. Secret avec ton token HF et une clé API :
   ```bash
   kubectl create secret generic vllm-secret \
     --from-literal=hf-token='hf_...' --from-literal=api-key='sk-...'
   ```
   (modèle : `vllm-secret.example.yaml`)
2. Dans `vllm-deployment.yaml` : change `--model=...`, ajoute la quantization/len voulues, monte le
   token en env et protège l'API :
   ```yaml
   env:
   - name: HUGGING_FACE_HUB_TOKEN
     valueFrom: { secretKeyRef: { name: vllm-secret, key: hf-token } }
   - name: VLLM_API_KEY
     valueFrom: { secretKeyRef: { name: vllm-secret, key: api-key } }
   ```
3. Pour **persister les poids** (éviter de re-télécharger) : remplace le volume `hf-cache` (emptyDir)
   par un **PVC**.

## Ce que tu retiens (transposable GKE)

- Service GPU stateful = **Deployment (1 replica) + Service + Secret + volume cache + `/dev/shm`**.
- `runtimeClassName: nvidia` + `nvidia.com/gpu: 1` : identique sur GKE.
- **readinessProbe /health** : le Service ne route qu'une fois le modèle chargé.

## Nettoyer

```bash
kubectl delete -f 03-vllm/vllm-deployment.yaml -f 03-vllm/vllm-service.yaml
```
