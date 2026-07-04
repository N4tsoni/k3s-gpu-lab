# K3 Labs — raccourcis. Suppose:  source scripts/env.sh  (KUBECONFIG + kubectl dans le PATH)
.DEFAULT_GOAL := help

help: ## Liste les cibles
	@grep -E '^[a-zA-Z0-9_-]+:.*?## ' $(MAKEFILE_LIST) | awk 'BEGIN{FS=":.*?## "}{printf "  \033[36m%-16s\033[0m %s\n", $$1, $$2}'

## --- install (sur le node k3s) ---
install-k3s: ## Installe k3s single-node
	./install/install-k3s.sh
install-gpu: ## Ajoute le support GPU NVIDIA
	./install/install-gpu.sh

## --- accès ---
connect: ## Récupère kubeconfig + kubectl (voir .env pour un node distant)
	./scripts/connect.sh
nodes: ## État cluster + GPU
	kubectl get nodes -o wide
	@echo "GPU allocatable:"; kubectl get node -o jsonpath='{.items[0].status.allocatable.nvidia\.com/gpu}{"\n"}'

## --- modules ---
basics-up: ## 01 - déploie nginx
	kubectl apply -f 01-basics/
basics-down:
	kubectl delete -f 01-basics/ --ignore-not-found

gpu-smi: ## 02 - pod GPU nvidia-smi
	kubectl apply -f 02-gpu/gpu-smi-pod.yaml
	kubectl wait --for=condition=Ready pod/gpu-smi --timeout=120s || true
	kubectl logs gpu-smi
gpu-down:
	kubectl delete -f 02-gpu/ --ignore-not-found

vllm-up: ## 03 - déploie vLLM (modèle public par défaut)
	kubectl apply -f 03-vllm/vllm-deployment.yaml -f 03-vllm/vllm-service.yaml
vllm-down:
	kubectl delete -f 03-vllm/vllm-deployment.yaml -f 03-vllm/vllm-service.yaml --ignore-not-found

clean: basics-down gpu-down vllm-down ## Nettoie tous les workloads du lab

.PHONY: help install-k3s install-gpu connect nodes basics-up basics-down gpu-smi gpu-down vllm-up vllm-down clean
