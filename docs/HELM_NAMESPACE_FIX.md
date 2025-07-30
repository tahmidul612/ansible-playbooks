# Helm Namespace Fix Documentation

## Issue
When deploying applications with Helm, you may encounter this error:
```
Error: Unable to continue with install: Namespace "doc-chain-backend" in namespace "" exists and cannot be imported into the current release: invalid ownership metadata
```

This occurs when a namespace exists but wasn't created with the proper Helm labels and annotations.

## Root Cause
The namespace was created with `kubectl create namespace` which doesn't add the required Helm metadata:
- Label: `app.kubernetes.io/managed-by: Helm`
- Annotation: `meta.helm.sh/release-name: <namespace-name>`
- Annotation: `meta.helm.sh/release-namespace: <namespace-name>`

## Solution

### Option 1: Fix Existing Namespace
For an already existing namespace, run:
```bash
kubectl label namespace doc-chain-backend app.kubernetes.io/managed-by=Helm --overwrite
kubectl annotate namespace doc-chain-backend meta.helm.sh/release-name=doc-chain-backend --overwrite
kubectl annotate namespace doc-chain-backend meta.helm.sh/release-namespace=doc-chain-backend --overwrite
```

Or use the provided script:
```bash
./scripts/fix-helm-namespace.sh doc-chain-backend
```

### Option 2: Update GitHub Actions Workflow
Replace the namespace creation in your GitHub Actions workflow:

**Before:**
```yaml
kubectl create namespace doc-director --dry-run=client -o yaml | kubectl apply -f -
```

**After:**
```yaml
# Create namespace with Helm labels
cat <<EOF | kubectl apply -f -
apiVersion: v1
kind: Namespace
metadata:
  name: doc-director
  labels:
    app.kubernetes.io/managed-by: Helm
  annotations:
    meta.helm.sh/release-name: doc-director
    meta.helm.sh/release-namespace: doc-director
EOF
```

## Changes Applied
The following files have been updated to fix this issue:

1. **Frontend** (`/home/aryan/Documents/repos/doc-chain-ai-new/.github/workflows/deploy.yml`)
   - Updated namespace creation for `doc-director`

2. **Backend** (`/home/aryan/Documents/repos/Doc_Chain_Backend/.github/workflows/deploy.yml`)
   - Updated namespace creation for `doc-chain-backend`

3. **Ansible Playbooks** (`/home/aryan/Documents/repos/ansible-playbooks/playbooks/deploy-applications.yml`)
   - Updated to create namespaces with Helm labels

## Prevention
Always create namespaces with proper Helm metadata when deploying Helm charts. This ensures Helm can properly manage the namespace lifecycle.