#!/bin/bash
# Script to fix namespace ownership for Helm deployments

NAMESPACE=$1

if [ -z "$NAMESPACE" ]; then
    echo "Usage: $0 <namespace>"
    echo "Example: $0 doc-chain-backend"
    exit 1
fi

echo "Fixing Helm ownership for namespace: $NAMESPACE"

# Check if namespace exists
if ! kubectl get namespace "$NAMESPACE" >/dev/null 2>&1; then
    echo "Error: Namespace $NAMESPACE does not exist"
    exit 1
fi

# Add Helm labels and annotations
echo "Adding Helm labels..."
kubectl label namespace "$NAMESPACE" app.kubernetes.io/managed-by=Helm --overwrite

echo "Adding Helm annotations..."
kubectl annotate namespace "$NAMESPACE" meta.helm.sh/release-name="$NAMESPACE" --overwrite
kubectl annotate namespace "$NAMESPACE" meta.helm.sh/release-namespace="$NAMESPACE" --overwrite

echo "Namespace $NAMESPACE is now ready for Helm deployments!"

# Verify the changes
echo ""
echo "Verification:"
kubectl get namespace "$NAMESPACE" -o jsonpath='{.metadata.labels}' | jq .
kubectl get namespace "$NAMESPACE" -o jsonpath='{.metadata.annotations}' | jq .