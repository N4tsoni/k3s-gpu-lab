#!/usr/bin/env bash
# Configure kubectl (userspace) pour parler au cluster k3s.
#
# 2 modes :
#  - REMOTE : récupère le kubeconfig d'un node k3s distant par SSH.
#      K3S_HOST=<ip|hostname>  K3S_USER=<user>  ./scripts/connect.sh
#  - LOCAL  : tu es DÉJÀ sur le node k3s -> copie /etc/rancher/k3s/k3s.yaml
#      ./scripts/connect.sh            (sans K3S_HOST)
#
# Optionnel : mets ces variables dans un fichier .env (gitignoré) à la racine.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
[ -f "$REPO/.env" ] && set -a && . "$REPO/.env" && set +a

K3S_HOST="${K3S_HOST:-}"
K3S_USER="${K3S_USER:-$USER}"
SSH_KEY="${SSH_KEY:-$HOME/.ssh/id_ed25519}"
KCFG="$REPO/.kube/config"
BIN="$REPO/bin"
mkdir -p "$REPO/.kube" "$BIN"

if [ -n "$K3S_HOST" ]; then
  echo "==> REMOTE : kubeconfig depuis $K3S_USER@$K3S_HOST"
  ssh -o StrictHostKeyChecking=accept-new -i "$SSH_KEY" "$K3S_USER@$K3S_HOST" \
      'sudo cat /etc/rancher/k3s/k3s.yaml' > "$KCFG"
  sed -i "s#server: https://127.0.0.1:6443#server: https://$K3S_HOST:6443#g" "$KCFG"
else
  echo "==> LOCAL : copie de /etc/rancher/k3s/k3s.yaml"
  sudo cat /etc/rancher/k3s/k3s.yaml > "$KCFG"
fi
chmod 600 "$KCFG"

if ! [ -x "$BIN/kubectl" ]; then
  echo "==> Installation kubectl (userspace)"
  VER="$(curl -sL https://dl.k8s.io/release/stable.txt)"
  curl -sL "https://dl.k8s.io/release/$VER/bin/linux/amd64/kubectl" -o "$BIN/kubectl"
  chmod +x "$BIN/kubectl"
fi

echo "==> Test"
KUBECONFIG="$KCFG" "$BIN/kubectl" get nodes
echo; echo "OK -> maintenant :  source scripts/env.sh"
