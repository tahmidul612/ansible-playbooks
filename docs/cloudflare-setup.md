# Cloudflare DNS Setup Guide

This guide covers the manual DNS configuration required in Cloudflare for your Kubernetes cluster domains.

## Overview

Since this is a cloud-agnostic setup without cloud provider load balancers, DNS records must point directly to your VM public IPs. cert-manager uses HTTP-01 challenge which requires direct access to your servers.

## Required DNS Records

### Basic Setup

For each application domain, create A records pointing to your VM public IPs:

| Type | Name | Content | TTL | Proxied |
|------|------|---------|-----|---------|
| A | `doc-director` | `<worker-node-public-ip>` | Auto | ❌ |
| A | `api.doc-director` | `<worker-node-public-ip>` | Auto | ❌ |
| A | `k8s-dashboard` | `<master-node-public-ip>` | Auto | ❌ |

### Advanced Setup (Multiple Workers)

For load distribution across multiple worker nodes:

| Type | Name | Content | TTL | Proxied |
|------|------|---------|-----|---------|
| A | `doc-director` | `<worker-1-public-ip>` | 300 | ❌ |
| A | `doc-director` | `<worker-2-public-ip>` | 300 | ❌ |
| A | `api.doc-director` | `<worker-1-public-ip>` | 300 | ❌ |
| A | `api.doc-director` | `<worker-2-public-ip>` | 300 | ❌ |

## Configuration Steps

### 1. Access Cloudflare Dashboard

1. Log into [Cloudflare Dashboard](https://dash.cloudflare.com)
2. Select your domain
3. Go to **DNS** → **Records**

### 2. Create A Records

For each domain:

1. Click **Add record**
2. Select **Type**: `A`
3. Enter **Name**: `doc-director` (or subdomain)
4. Enter **IPv4 address**: Your VM's public IP
5. Set **TTL**: `Auto` (or `300` for faster updates)
6. Ensure **Proxy status** is **DNS only** (gray cloud)
7. Click **Save**

### 3. Verify DNS Propagation

```bash
# Check DNS resolution
nslookup doc-director.yourdomain.com
dig doc-director.yourdomain.com A

# Test from multiple locations
dig @8.8.8.8 doc-director.yourdomain.com
dig @1.1.1.1 doc-director.yourdomain.com
```

## Important Notes

### Proxy Status (Critical)

**⚠️ NEVER enable Cloudflare proxy (orange cloud) for these records**

- cert-manager needs direct access for ACME HTTP-01 challenge
- MetalLB LoadBalancer services require direct IP access
- NGINX Ingress Controller needs to see real client IPs

### TTL Recommendations

- **Development**: Use TTL 300 (5 minutes) for fast DNS updates
- **Production**: Use TTL Auto (default) for better caching
- **Migrations**: Temporarily reduce TTL before IP changes

### Security Considerations

Since DNS points directly to your VMs:

1. Ensure firewall rules only allow HTTP/HTTPS traffic
2. Use security groups to restrict SSH access
3. Keep VMs updated with security patches
4. Monitor for unusual traffic patterns

## API Token (Optional Future Enhancement)

To enable future DNS automation with cert-manager DNS-01 challenge:

### Create API Token

1. Go to **My Profile** → **API Tokens**
2. Click **Create Token**
3. Use **Custom token** template:
   - **Token name**: `cert-manager-dns`
   - **Permissions**:
     - `Zone:Zone Settings:Read`
     - `Zone:Zone:Read`
     - `Zone:DNS:Edit`
   - **Zone Resources**: Include your domain
   - **IP Address Filtering**: Optional (restrict to cluster IPs)

4. Click **Continue to summary** → **Create Token**
5. Save the token securely

### Store Token in Kubernetes

```bash
kubectl create secret generic cloudflare-api-token \
  --from-literal=api-token=<your-token> \
  -n cert-manager
```

### Future DNS-01 ClusterIssuer

```yaml
apiVersion: cert-manager.io/v1
kind: ClusterIssuer
metadata:
  name: letsencrypt-dns
spec:
  acme:
    server: https://acme-v02.api.letsencrypt.org/directory
    email: admin@yourdomain.com
    privateKeySecretRef:
      name: letsencrypt-dns
    solvers:
    - dns01:
        cloudflare:
          apiTokenSecretRef:
            name: cloudflare-api-token
            key: api-token
```

## Example Configuration

For domain `example.com` with VMs:
- Master: `203.0.113.10`
- Worker 1: `203.0.113.11`  
- Worker 2: `203.0.113.12`

### DNS Records

```
doc-director.example.com        A    203.0.113.11
doc-director.example.com        A    203.0.113.12
api.doc-director.example.com    A    203.0.113.11
api.doc-director.example.com    A    203.0.113.12
k8s-dashboard.example.com       A    203.0.113.10
```

### Verification

```bash
# Should return both worker IPs
dig doc-director.example.com

# Should return single master IP
dig k8s-dashboard.example.com

# Test HTTPS (after cert-manager setup)
curl -I https://doc-director.example.com
```

## Troubleshooting

### DNS Not Resolving

1. Check record syntax and IP format
2. Verify proxy status is "DNS only"
3. Wait for propagation (up to 24 hours globally)
4. Test with different DNS servers

### Certificate Issues

1. Ensure A record points to correct IP
2. Verify HTTP port 80 is accessible
3. Check NGINX Ingress Controller status
4. Review cert-manager logs

### Load Balancing Issues

1. Verify both IPs are accessible
2. Check MetalLB IP allocation
3. Ensure all worker nodes are healthy
4. Monitor connection distribution

## Next Steps

After DNS setup:

1. Deploy cluster with Ansible
2. Verify ingress and certificates
3. Test application access
4. Monitor DNS resolution
5. Plan for certificate renewal