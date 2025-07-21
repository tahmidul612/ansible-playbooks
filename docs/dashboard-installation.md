# Kubernetes Dashboard Installation

This document covers the installation and configuration of the Kubernetes Dashboard with secure token-based authentication.

## Overview

The Kubernetes Dashboard provides a web-based user interface for managing Kubernetes clusters. This setup includes:

- Dashboard deployment with HTTPS support
- Admin service account with cluster-admin privileges
- Token-based authentication
- Multiple access methods (NodePort, Port Forward, Proxy)

## Prerequisites

- Functional Kubernetes cluster deployed with this project
- kubectl configured and accessible
- Cluster nodes in Ready state

## Installation Methods

### Method 1: Using Deploy Script (Recommended)

```bash
./deploy.sh install-dashboard
```

### Method 2: Direct Ansible Playbook

```bash
ansible-playbook playbooks/install_dashboard.yml
```

### Method 3: Custom Configuration

With custom dashboard version:

```bash
ansible-playbook playbooks/install_dashboard.yml \
  -e k8s_dashboard_version=2.6.1 \
  -e k8s_dashboard_create_admin=true
```

## What Gets Installed

### Dashboard Components

1. **kubernetes-dashboard** - Main dashboard deployment
2. **dashboard-metrics-scraper** - Metrics collection service
3. **Admin service account** - For authentication
4. **ClusterRoleBinding** - Grants cluster-admin privileges

### Network Configuration

The installation creates:

- **ClusterIP service** on port 443
- **Optional NodePort service** for direct access
- **Admin token** for authentication

## Access Methods

After installation, you can access the dashboard using several methods:

### Method 1: NodePort Access (Direct)

Check the NodePort service:

```bash
kubectl get svc kubernetes-dashboard-nodeport -n kubernetes-dashboard
```

Access at: `https://YOUR_VM_IP:30443`

### Method 2: Port Forwarding (Secure)

Set up port forwarding:

```bash
kubectl port-forward -n kubernetes-dashboard \
  service/kubernetes-dashboard 8443:443
```

Access at: `https://localhost:8443`

### Method 3: kubectl proxy

Start the proxy:

```bash
kubectl proxy --port=8001
```

Access at: `http://localhost:8001/api/v1/namespaces/kubernetes-dashboard/services/https:kubernetes-dashboard:/proxy/`

### Method 4: Ingress Controller (Advanced)

For subdomain access, see [Dashboard Domain Access](dashboard-domain-access.md).

## Authentication

### Getting the Admin Token

The installation creates an admin service account. Get the token:

```bash
kubectl -n kubernetes-dashboard create token admin-user
```

### Using the Token

1. Navigate to the Dashboard URL
2. Select "Token" authentication method
3. Paste the token from the command above
4. Click "Sign in"

### Token Expiration

Tokens expire after 1 hour by default. Generate a new token when needed:

```bash
kubectl -n kubernetes-dashboard create token admin-user
```

## Configuration Files

After installation, check these files on your master node:

### Access Instructions

Location: `~/kubernetes-dashboard-access.txt`

Contains:

- Access URLs for all methods
- Current admin token
- Security notes
- Troubleshooting commands

## Verification

### Check Installation Status

```bash
# Verify pods are running
kubectl get pods -n kubernetes-dashboard

# Expected output:
# NAME                                         READY   STATUS    RESTARTS   AGE
# dashboard-metrics-scraper-xxx                1/1     Running   0          2m
# kubernetes-dashboard-xxx                     1/1     Running   0          2m
```

### Check Services

```bash
kubectl get svc -n kubernetes-dashboard

# Expected output:
# NAME                        TYPE        CLUSTER-IP      EXTERNAL-IP   PORT(S)
# dashboard-metrics-scraper   ClusterIP   10.x.x.x        <none>        8000/TCP
# kubernetes-dashboard        ClusterIP   10.x.x.x        <none>        443/TCP
```

### Test Access

```bash
# Test internal connectivity
kubectl port-forward -n kubernetes-dashboard \
  service/kubernetes-dashboard 8443:443 &

# Test connection (should return HTML or certificate error)
curl -k https://localhost:8443

# Stop port forward
pkill -f "kubectl port-forward"
```

## Troubleshooting

### Common Issues

#### 1. Pods Not Running

**Problem:** Dashboard pods stuck in Pending or CrashLoopBackOff

**Solutions:**

```bash
# Check pod status
kubectl describe pods -n kubernetes-dashboard

# Check node resources
kubectl top nodes

# Check events
kubectl get events -n kubernetes-dashboard --sort-by='.lastTimestamp'
```

#### 2. Service Not Accessible

**Problem:** Cannot access dashboard through any method

**Debug Steps:**

```bash
# Verify service exists
kubectl get svc -n kubernetes-dashboard

# Check endpoints
kubectl get endpoints -n kubernetes-dashboard

# Test service connectivity
kubectl run test-pod --image=busybox --rm -it -- wget -q --spider \
  https://kubernetes-dashboard.kubernetes-dashboard.svc.cluster.local
```

#### 3. Authentication Issues

**Problem:** Token rejected or login fails

**Solutions:**

```bash
# Verify service account exists
kubectl get sa admin-user -n kubernetes-dashboard

# Check role binding
kubectl get clusterrolebinding admin-user

# Generate fresh token
kubectl -n kubernetes-dashboard create token admin-user --duration=24h
```

#### 4. Certificate Warnings

**Problem:** Browser shows "Not Secure" warnings

**Expected Behavior:** This is normal for self-signed certificates

**Solutions:**

1. **Accept the warning** and proceed (safe for internal use)
2. **Add certificate exception** in your browser
3. **Use domain access** with proper certificates (see [Dashboard Domain Access](dashboard-domain-access.md))

### Port Forward Issues

**Problem:** Port forwarding fails or connection resets

**Solutions:**

```bash
# Try different local port
kubectl port-forward -n kubernetes-dashboard \
  service/kubernetes-dashboard 9443:443

# Use pod name instead of service
POD_NAME=$(kubectl get pod -n kubernetes-dashboard \
  -l k8s-app=kubernetes-dashboard -o jsonpath='{.items[0].metadata.name}')
kubectl port-forward -n kubernetes-dashboard pod/$POD_NAME 8443:8443
```

## Security Considerations

### Production Recommendations

1. **Create restricted service accounts** instead of using cluster-admin
2. **Use network policies** to restrict dashboard access
3. **Enable audit logging** to monitor dashboard usage
4. **Regular token rotation** for enhanced security
5. **HTTPS-only access** - never use HTTP in production

### Restricted Service Account Example

Instead of cluster-admin, create a more restricted account:

```yaml
apiVersion: v1
kind: ServiceAccount
metadata:
  name: dashboard-user
  namespace: kubernetes-dashboard
---
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRole
metadata:
  name: dashboard-user-role
rules:
- apiGroups: [""]
  resources: ["pods", "services", "configmaps", "secrets"]
  verbs: ["get", "list"]
- apiGroups: ["apps"]
  resources: ["deployments", "replicasets"]
  verbs: ["get", "list"]
---
apiVersion: rbac.authorization.k8s.io/v1
kind: ClusterRoleBinding
metadata:
  name: dashboard-user-binding
roleRef:
  apiGroup: rbac.authorization.k8s.io
  kind: ClusterRole
  name: dashboard-user-role
subjects:
- kind: ServiceAccount
  name: dashboard-user
  namespace: kubernetes-dashboard
```

### Network Security

- **Use firewall rules** to restrict access to dashboard ports
- **VPN access** for remote management
- **IP whitelisting** in ingress controllers
- **TLS termination** at load balancer level

## Configuration Options

### Dashboard Version

The default version is 2.7.0. To use a different version:

```bash
ansible-playbook playbooks/install_dashboard.yml \
  -e k8s_dashboard_version=2.6.1
```

### Skip Admin User Creation

To install dashboard without the admin service account:

```bash
ansible-playbook playbooks/install_dashboard.yml \
  -e k8s_dashboard_create_admin=false
```

### Custom Namespace

By default, dashboard is installed in `kubernetes-dashboard` namespace. This is recommended and should not be changed.

## Maintenance

### Regular Tasks

1. **Monitor pod health:**

   ```bash
   kubectl get pods -n kubernetes-dashboard
   ```

2. **Check resource usage:**

   ```bash
   kubectl top pods -n kubernetes-dashboard
   ```

3. **Review logs:**

   ```bash
   kubectl logs -n kubernetes-dashboard deployment/kubernetes-dashboard
   ```

### Updates

To update the dashboard:

1. **Change version** in configuration
2. **Re-run installation** playbook
3. **Verify** new pods are running
4. **Test access** methods

### Cleanup

To remove the dashboard:

```bash
# Remove dashboard deployment
kubectl delete namespace kubernetes-dashboard

# Remove cluster role binding
kubectl delete clusterrolebinding admin-user
```

## Related Documentation

- [Dashboard Domain Access Setup](dashboard-domain-access.md)
- [Main Deployment Guide](../README.md)
- [Health Check Documentation](health-checks.md)
- [Troubleshooting Guide](troubleshooting.md)

## References

- [Official Kubernetes Dashboard Documentation](https://kubernetes.io/docs/tasks/access-application-cluster/web-ui-dashboard/)
- [Dashboard GitHub Repository](https://github.com/kubernetes/dashboard)
- [RBAC Authorization](https://kubernetes.io/docs/reference/access-authn-authz/rbac/)
