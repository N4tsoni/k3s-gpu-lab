#!/usr/bin/env bash
# Ajoute le support GPU NVIDIA à un cluster k3s existant.
# Pré-requis : un driver NVIDIA fonctionnel sur l'hôte (`nvidia-smi` doit marcher).
# À lancer SUR le node k3s.
set -euo pipefail

echo "==> Vérif driver NVIDIA"
nvidia-smi -L || { echo "ERREUR: driver NVIDIA absent. Installe-le d'abord (nvidia-smi doit fonctionner)."; exit 1; }

echo "==> Installation du NVIDIA Container Toolkit"
if ! command -v nvidia-ctk >/dev/null; then
  curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey \
    | sudo gpg --dearmor -o /usr/share/keyrings/nvidia-container-toolkit-keyring.gpg
  curl -s -L https://nvidia.github.io/libnvidia-container/stable/deb/nvidia-container-toolkit.list \
    | sed 's#deb https://#deb [signed-by=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg] https://#g' \
    | sudo tee /etc/apt/sources.list.d/nvidia-container-toolkit.list >/dev/null
  sudo apt-get update -y
  sudo apt-get install -y nvidia-container-toolkit
fi

echo "==> Redémarrage de k3s (pour qu'il détecte le runtime nvidia dans containerd)"
sudo systemctl restart k3s
sleep 8

echo "==> RuntimeClass 'nvidia' + NVIDIA device plugin"
sudo k3s kubectl apply -f "$(dirname "$0")/nvidia-gpu.yaml"

echo "==> Attente de la ressource GPU"
for i in $(seq 1 30); do
  cap=$(sudo k3s kubectl get node -o jsonpath='{.items[0].status.allocatable.nvidia\.com/gpu}' 2>/dev/null || true)
  [ "${cap:-0}" = "1" ] && break
  sleep 4
done
echo "GPU allocatable = $(sudo k3s kubectl get node -o jsonpath='{.items[0].status.allocatable.nvidia\.com/gpu}')"
echo
echo "OK. Teste :  kubectl apply -f 02-gpu/gpu-smi-pod.yaml && kubectl logs gpu-smi"
