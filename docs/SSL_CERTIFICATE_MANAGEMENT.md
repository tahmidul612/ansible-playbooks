# SSL Certificate Management with Let's Encrypt

This document describes how SSL/TLS certificates are automatically managed in this Kubernetes cluster using cert-manager and Let's Encrypt.

## Overview

The cluster uses **cert-manager** with **Let's Encrypt** ACME protocol to automatically issue, manage, and renew SSL certificates for all domains. This provides:

- ✅ **Automatic certificate issuance** for new domains
- ✅ **Automatic certificate renewal** before expiry (30 days before)
- ✅ **Free, trusted SSL certificates** from Let's Encrypt
- ✅ **HTTP-01 challenge validation** via nginx-ingress
- ✅ **Production and staging environments** for testing

## Architecture

```
Domain Request → nginx-ingress → cert-manager → Let's Encrypt ACME → SSL Certificate
                      ↓                                                        ↓
                 HTTP-01 Challenge ←←←←←←←←←←←←←←←←←←←←←←←←←←←←←←←← Certificate Secret
```

### Components

1. **cert-manager**: Kubernetes-native certificate management
2. **ClusterIssuers**: Let's Encrypt ACME configuration (prod + staging)
3. **nginx-ingress**: HTTP-01 challenge solver
4. **Certificate**: Kubernetes resource representing SSL certificate
5. **Secret**: Stores the actual certificate and private key

## Configuration

### ClusterIssuers

Two ClusterIssuers are configured:

#### Production (letsencrypt-prod)
```yaml
apiVersion: cert-manager.io/v1
kind: ClusterIssuer
metadata:
  name: letsencrypt-prod
spec:
  acme:
    server: https://acme-v02.api.letsencrypt.org/directory
    email: admin@tahmidul612.com
    privateKeySecretRef:
      name: letsencrypt-prod
    solvers:
    - http01:
        ingress:
          class: nginx
```

#### Staging (letsencrypt-staging)
```yaml
apiVersion: cert-manager.io/v1
kind: ClusterIssuer
metadata:
  name: letsencrypt-staging
spec:
  acme:
    server: https://acme-staging-v02.api.letsencrypt.org/directory
    email: admin@tahmidul612.com
    privateKeySecretRef:
      name: letsencrypt-staging
    solvers:
    - http01:
        ingress:
          class: nginx
```

## Automatic Certificate Issuance

When you create an Ingress with TLS configuration and the cert-manager annotation, certificates are automatically issued:

```yaml
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: my-app-ingress
  namespace: my-namespace
  annotations:
    cert-manager.io/cluster-issuer: "letsencrypt-prod"
    nginx.ingress.kubernetes.io/ssl-redirect: "true"
    nginx.ingress.kubernetes.io/force-ssl-redirect: "true"
spec:
  ingressClassName: nginx
  tls:
    - hosts:
        - my-app.yourdomain.com
      secretName: my-app-tls
  rules:
    - host: my-app.yourdomain.com
      http:
        paths:
          - path: /
            pathType: Prefix
            backend:
              service:
                name: my-app-service
                port:
                  number: 80
```

**What happens automatically:**
1. cert-manager detects the Ingress with `cert-manager.io/cluster-issuer` annotation
2. Creates a Certificate resource automatically
3. Initiates ACME challenge with Let's Encrypt
4. Creates temporary ingress rule for HTTP-01 challenge
5. Let's Encrypt validates domain ownership
6. Issues certificate and stores in Secret (`my-app-tls`)
7. nginx-ingress uses the certificate for HTTPS

## DNS Requirements

**Critical**: For HTTP-01 challenges to work, your domain must:

1. **Resolve to your cluster's public IP**
   ```bash
   nslookup my-app.yourdomain.com
   # Should return your VM's public IP
   ```

2. **Be accessible on HTTP (port 80)** for challenge validation
   - Don't use Cloudflare proxy (orange cloud) during validation
   - Use "DNS only" (gray cloud) in Cloudflare

3. **Point to the correct LoadBalancer IP**
   ```bash
   kubectl get svc -n ingress-nginx ingress-nginx-controller
   # EXTERNAL-IP should match your domain's A record
   ```

## Managing Certificates

### Check Certificate Status

```bash
# View all certificates
kubectl get certificates -A

# Check specific certificate
kubectl describe certificate my-app-tls -n my-namespace

# Check certificate ready status
kubectl get certificate my-app-tls -n my-namespace -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}'
```

### Monitor Certificate Process

```bash
# Check challenges (HTTP-01 validation)
kubectl get challenges -A

# Check orders (ACME requests)
kubectl get orders -A

# Check certificate requests
kubectl get certificaterequests -A
```

### Using the Management Playbook

A comprehensive management playbook is provided:

```bash
# Check status of all certificates
ansible-playbook -i inventory/hosts.yml playbooks/manage-ssl-certificates.yml

# Force renewal of expiring certificates
ansible-playbook -i inventory/hosts.yml playbooks/manage-ssl-certificates.yml -e force_renewal=true

# Clean up failed certificate resources
ansible-playbook -i inventory/hosts.yml playbooks/manage-ssl-certificates.yml -e cleanup_failed=true

# Verify DNS resolution for all domains
ansible-playbook -i inventory/hosts.yml playbooks/manage-ssl-certificates.yml -e verify_dns=true
```

## Troubleshooting

### Common Issues

#### 1. Certificate Stuck in Pending
```bash
# Check the certificate status
kubectl describe certificate my-app-tls -n my-namespace

# Common causes:
# - DNS not resolving to cluster IP
# - Domain not accessible on HTTP (port 80)
# - Cloudflare proxy enabled (use DNS only)
```

#### 2. Challenge Failed
```bash
# Check active challenges
kubectl get challenges -A

# Describe failed challenge
kubectl describe challenge <challenge-name> -n <namespace>

# Common causes:
# - HTTP-01 challenge path not accessible
# - Firewall blocking port 80
# - Incorrect ingress class
```

#### 3. Rate Limiting
Let's Encrypt has rate limits:
- **50 certificates per registered domain per week**
- **5 duplicate certificates per week**

Use staging environment for testing:
```yaml
annotations:
  cert-manager.io/cluster-issuer: "letsencrypt-staging"
```

#### 4. DNS Issues
```bash
# Test DNS resolution
nslookup my-app.yourdomain.com

# Test HTTP accessibility
curl -I http://my-app.yourdomain.com/.well-known/acme-challenge/test
```

### Debug Commands

```bash
# cert-manager logs
kubectl logs -n cert-manager deployment/cert-manager

# nginx-ingress logs
kubectl logs -n ingress-nginx deployment/ingress-nginx-controller

# Check ClusterIssuer status
kubectl describe clusterissuer letsencrypt-prod

# Manual certificate creation test
kubectl apply -f - <<EOF
apiVersion: cert-manager.io/v1
kind: Certificate
metadata:
  name: test-certificate
  namespace: default
spec:
  secretName: test-certificate-tls
  issuerRef:
    name: letsencrypt-staging
    kind: ClusterIssuer
  dnsNames:
    - test.yourdomain.com
EOF
```

## Certificate Lifecycle

1. **Issuance**: Automatic when Ingress is created
2. **Storage**: Certificate stored in Kubernetes Secret
3. **Renewal**: Automatic 30 days before expiry
4. **Rotation**: nginx-ingress automatically picks up renewed certificates

## Security Best Practices

1. **Use production ClusterIssuer** for live domains
2. **Test with staging ClusterIssuer** first
3. **Monitor certificate expiry** regularly
4. **Keep cert-manager updated** for latest security fixes
5. **Backup certificate secrets** if needed
6. **Use strong TLS configuration** in nginx-ingress

## Integration with Applications

When deploying applications via Helm or kubectl:

```yaml
# In your application's Ingress resource
metadata:
  annotations:
    cert-manager.io/cluster-issuer: "letsencrypt-prod"
spec:
  tls:
    - hosts:
        - "{{ .Values.ingress.host }}"
      secretName: "{{ .Values.app.name }}-tls"
```

The certificate will be automatically issued and managed for your application domain.

## Monitoring and Alerts

Consider setting up monitoring for:
- Certificate expiry dates
- Failed certificate issuance
- ACME challenge failures
- cert-manager pod health

Example Prometheus alert:
```yaml
- alert: CertificateExpiringSoon
  expr: cert_manager_certificate_expiration_timestamp_seconds - time() < 7*24*3600
  labels:
    severity: warning
  annotations:
    summary: "Certificate expiring in less than 7 days"
```

## Support

For issues:
1. Check this documentation
2. Review cert-manager logs
3. Verify DNS configuration
4. Test with staging ClusterIssuer
5. Check Let's Encrypt status page