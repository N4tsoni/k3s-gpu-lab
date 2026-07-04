#!/usr/bin/env bash
# Installe un cluster k3s single-node (control-plane + agent) sur une machine Linux.
# Testé sur Ubuntu/Debian. À lancer SUR la machine qui sera le node.
#   curl -sfL https://get.k3s.io | ...  (officiel, rien de custom)
set -euo pipefail

echo "==> Installation de k3s (single-node)"
curl -sfL https://get.k3s.io | INSTALL_K3S_EXEC="--write-kubeconfig-mode 644" sh -

echo "==> Attente du node Ready"
for i in $(seq 1 30); do
  sudo k3s kubectl get nodes 2>/dev/null | grep -q " Ready " && break
  sleep 3
done
sudo k3s kubectl get nodes -o wide

# kubeconfig utilisable par l'utilisateur courant (sans sudo)
install -d -m 0700 "$HOME/.kube"
sudo cp /etc/rancher/k3s/k3s.yaml "$HOME/.kube/config"
sudo chown "$(id -u):$(id -g)" "$HOME/.kube/config"
chmod 600 "$HOME/.kube/config"
sudo ln -sf /usr/local/bin/k3s /usr/local/bin/kubectl

echo
echo "OK. k3s installé. Teste :  kubectl get nodes"
echo "GPU ? -> lance ensuite  install/install-gpu.sh"
echo "Désinstaller tout k3s :  /usr/local/bin/k3s-uninstall.sh"
