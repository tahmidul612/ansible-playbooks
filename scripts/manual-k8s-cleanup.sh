#!/bin/bash
# Manual Kubernetes cleanup script
# Run this on each node if Ansible cleanup fails

set -e

echo "Starting manual Kubernetes cleanup..."

# Reset kubeadm if it exists
if command -v kubeadm &> /dev/null; then
    echo "Resetting kubeadm..."
    sudo kubeadm reset -f || true
fi

# Stop services
echo "Stopping Kubernetes services..."
sudo systemctl stop kubelet || true
sudo systemctl disable kubelet || true

# Unhold packages
echo "Unholding packages..."
for pkg in kubeadm kubectl kubelet kubernetes-cni; do
    sudo apt-mark unhold $pkg 2>/dev/null || true
done

# Force remove with dpkg
echo "Force removing packages with dpkg..."
for pkg in kubeadm kubectl kubelet kubernetes-cni; do
    sudo dpkg --remove --force-remove-reinstreq $pkg 2>/dev/null || true
done

# Clean up with apt
echo "Cleaning up with apt..."
sudo apt-get remove --purge -y kubeadm kubectl kubelet kubernetes-cni 2>/dev/null || true
sudo apt-get autoremove -y
sudo apt-get autoclean -y
sudo apt-get -f install -y

# Remove directories
echo "Removing Kubernetes directories..."
sudo rm -rf /etc/kubernetes
sudo rm -rf /var/lib/kubelet
sudo rm -rf /var/lib/etcd
sudo rm -rf /etc/cni
sudo rm -rf /opt/cni
sudo rm -rf ~/.kube

# Remove repository files
echo "Removing repository files..."
sudo rm -f /etc/apt/sources.list.d/kubernetes.list
sudo rm -f /etc/apt/keyrings/kubernetes-*
sudo rm -f /usr/share/keyrings/kubernetes-*

# Clean iptables
echo "Cleaning iptables rules..."
sudo iptables -F
sudo iptables -t nat -F
sudo iptables -t mangle -F
sudo iptables -X

# Remove network interfaces
echo "Removing CNI network interfaces..."
for iface in $(ip link show | grep -E '^[0-9]+: (cni|flannel|cali|tunl|vxlan|weave)' | cut -d: -f2); do
    sudo ip link delete $iface 2>/dev/null || true
done

# Update apt cache
echo "Updating apt cache..."
sudo apt-get update

echo "Manual cleanup completed!"
echo "You may need to reboot the system for all changes to take effect."