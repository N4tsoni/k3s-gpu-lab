# À sourcer :  source scripts/env.sh
# Configure kubectl (local) pour pointer sur le cluster k3s de la VM 103.
_REPO="$(cd "$(dirname "${BASH_SOURCE[0]:-$0}")/.." && pwd)"
export KUBECONFIG="$_REPO/.kube/config"
export PATH="$_REPO/bin:$PATH"
echo "KUBECONFIG=$KUBECONFIG"
echo "kubectl -> $(command -v kubectl)"
