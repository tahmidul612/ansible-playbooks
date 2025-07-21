# Dashboard Domain Access Setup

This document provides instructions for setting up secure domain access to your Kubernetes Dashboard using Cloudflare DNS and Nginx Ingress Controller.

## Overview

The setup creates the following architecture:

```text
Internet → Cloudflare DNS → Azure VM → Nginx Ingress Controller → Dashboard Service
```

## Prerequisites

- Kubernetes cluster deployed using this project
- Dashboard installed (see [Dashboard Installation](dashboard-installation.md))
- Cloudflare account with domain management access
- Domain configured to use Cloudflare nameservers
- Ports 80, 443, and 16443 open on Azure VMs

## Quick Setup Guide

### Step 1: Configure Domain Variables

Update your configuration in `inventory/group_vars/k8s_dashboard.yml`:

```yaml
k8s_dashboard_domain: "your-subdomain.yourdomain.com"
letsencrypt_email: "admin@yourdomain.com"
```

### Step 2: Run the Setup

Execute the setup command:

```bash
./deploy.sh setup-dashboard-domain \
  --domain aibuddy-k8s.tahmidul612.com \
  --email admin@tahmidul612.com
```

### Step 3: Configure Cloudflare DNS

**CRITICAL STEP:** Configure your DNS in Cloudflare:

1. **Login to Cloudflare Dashboard**
2. **Select your domain** (e.g., `tahmidul612.com`)
3. **Navigate to DNS > Records**
4. **Add A record:**
   - **Type:** A
   - **Name:** `aibuddy-k8s` (subdomain part)
   - **IPv4 address:** Your master node's public IP
   - **TTL:** Auto
   - **Proxy status:** 🔴 **DNS only (grey cloud)** ⚠️ **CRITICAL!**

### Step 4: Verify and Access

1. **Wait 5-10 minutes** for DNS propagation
2. **Test DNS resolution:**

   ```bash
   nslookup aibuddy-k8s.tahmidul612.com
   dig aibuddy-k8s.tahmidul612.com
   ```

3. **Access your Dashboard:**
   - With standard ports: `https://aibuddy-k8s.tahmidul612.com`
   - With NodePort: `https://aibuddy-k8s.tahmidul612.com:30783`

## Components Installed

The setup installs and configures:

1. **Nginx Ingress Controller** - Routes external traffic to internal services
2. **cert-manager** (optional) - Manages Let's Encrypt SSL certificates
3. **Dashboard Ingress** - Exposes Dashboard through the ingress controller

## Configuration Files

After setup, check these files on your master node:

- `~/k8s-ingress-configs/nginx-ingress-info.txt` - Ingress controller details
- `~/k8s-ingress-configs/cert-manager-info.txt` - Certificate manager information
- `~/k8s-ingress-configs/dashboard-domain-access.txt` - Access instructions

## NodePort Information

Since the setup uses NodePort service type, you'll access the dashboard through specific ports:

- **HTTP NodePort:** 32555
- **HTTPS NodePort:** 30783

## Authentication

Use the existing Dashboard authentication system:

```bash
# Get admin token
kubectl -n kubernetes-dashboard create token admin-user
```

## Troubleshooting

### DNS Issues

**Problem:** Domain not resolving or "Site can't be reached"

**Solution:**

1. Verify DNS A record points to correct public IP
2. Ensure Cloudflare proxy is set to "DNS only" (grey cloud)
3. Wait 5-10 minutes for DNS propagation
4. Test DNS resolution with `nslookup` or `dig`

### Certificate Warnings

**Problem:** Browser shows "Not Secure" or certificate errors

**Expected:** This is normal when cert-manager is not fully configured with Let's Encrypt

**Solutions:**

1. Accept the self-signed certificate warning
2. Configure Let's Encrypt certificates (advanced setup)
3. Use staging certificates for testing

### Access Issues

**Problem:** 404 errors or connection refused

**Debug Steps:**

```bash
# Check ingress status
kubectl get ingress -n kubernetes-dashboard

# Check ingress controller logs
kubectl logs -n ingress-nginx deployment/ingress-nginx-controller

# Check dashboard service
kubectl get svc -n kubernetes-dashboard

# Direct NodePort access test
curl -k https://YOUR_VM_IP:30783
```

### Port Issues

**Problem:** Cannot access through standard ports (80/443)

**Solution:** Use NodePort access:

- HTTP: `http://aibuddy-k8s.tahmidul612.com:32555`
- HTTPS: `https://aibuddy-k8s.tahmidul612.com:30783`

## Security Considerations

### Production Recommendations

1. **Use Let's Encrypt certificates** for production deployments
2. **Restrict access by IP** if needed using Cloudflare rules
3. **Monitor certificate expiration** if using cert-manager
4. **Use restricted RBAC** instead of cluster-admin for Dashboard access
5. **Enable audit logging** for security monitoring

### Network Security

Ensure these ports are open on your Azure VMs:

- **Port 80** - HTTP traffic and Let's Encrypt challenges
- **Port 443** - HTTPS traffic
- **Port 30783** - HTTPS NodePort for Dashboard
- **Port 32555** - HTTP NodePort (optional)

## Advanced Configuration

### Custom Ingress Annotations

You can customize the ingress with additional annotations:

```yaml
annotations:
  nginx.ingress.kubernetes.io/backend-protocol: HTTPS
  nginx.ingress.kubernetes.io/ssl-redirect: "true"
  nginx.ingress.kubernetes.io/ssl-passthrough: "true"
  nginx.ingress.kubernetes.io/whitelist-source-range: "YOUR_IP/32"
```

### Let's Encrypt Integration

For automatic SSL certificates, ensure cert-manager ClusterIssuers are created:

```bash
# Check ClusterIssuers
kubectl get clusterissuers

# Expected output:
# letsencrypt-prod
# letsencrypt-staging
```

## Maintenance

### Regular Tasks

1. **Monitor ingress status:**

   ```bash
   kubectl get ingress -n kubernetes-dashboard
   ```

2. **Check certificate status** (if using Let's Encrypt):

   ```bash
   kubectl get certificate -n kubernetes-dashboard
   ```

3. **Review ingress controller logs:**

   ```bash
   kubectl logs -n ingress-nginx deployment/ingress-nginx-controller
   ```

### Updates

To update the domain or configuration:

1. Update `inventory/group_vars/k8s_dashboard.yml`
2. Re-run the setup command
3. Update DNS records if domain changed

## Related Documentation

- [Dashboard Installation Guide](dashboard-installation.md)
- [Kubernetes Cluster Setup](../README.md)
- [Troubleshooting Guide](troubleshooting.md)

## Support

For additional help:

1. Check the troubleshooting section above
2. Review configuration files in `~/k8s-ingress-configs/`
3. Examine Kubernetes logs using `kubectl logs`
4. Verify Cloudflare DNS configuration

## Example Complete Workflow

Here's a complete example from start to finish:

```bash
# 1. Set your configuration
export DOMAIN="dashboard.mycompany.com"
export EMAIL="admin@mycompany.com"
export VM_IP="20.25.30.35"  # Your Azure VM public IP

# 2. Run the setup
./deploy.sh setup-dashboard-domain --domain $DOMAIN --email $EMAIL

# 3. Configure Cloudflare DNS
# - Add A record: dashboard → 20.25.30.35
# - Set to DNS only mode (grey cloud)

# 4. Wait and test
sleep 300  # Wait 5 minutes
nslookup $DOMAIN

# 5. Access Dashboard
echo "Dashboard URL: https://$DOMAIN:30783"
kubectl -n kubernetes-dashboard create token admin-user
```
