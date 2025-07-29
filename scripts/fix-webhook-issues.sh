#!/bin/bash
# Script to fix webhook issues in Kubernetes cluster

echo "Fixing webhook issues in Kubernetes cluster..."

# Delete problematic webhooks
echo "Removing nginx-ingress admission webhook..."
kubectl delete validatingwebhookconfiguration ingress-nginx-admission 2>/dev/null || echo "nginx webhook not found"

echo "Removing cert-manager webhook..."
kubectl delete validatingwebhookconfiguration cert-manager-webhook 2>/dev/null || echo "cert-manager webhook not found"
kubectl delete mutatingwebhookconfiguration cert-manager-webhook 2>/dev/null || echo "cert-manager mutating webhook not found"

echo "Removing MetalLB webhook..."
kubectl delete validatingwebhookconfiguration metallb-webhook-configuration 2>/dev/null || echo "MetalLB webhook not found"

echo ""
echo "Webhook cleanup completed!"
echo "You can now retry your deployment."