# DNS-01 Challenge Setup for cert-manager

DNS-01 challenges validate domain ownership by creating TXT records in your DNS. This is more reliable than HTTP-01 challenges, especially when:
- Your services are behind firewalls
- Port 80 is blocked
- You have multiple servers/locations
- You need wildcard certificates

## Supported DNS Providers

cert-manager supports many DNS providers. Here are the most common ones:

### 1. Cloudflare

**Get API Token:**
1. Go to https://dash.cloudflare.com/profile/api-tokens
2. Create token with permissions:
   - Zone:DNS:Edit
   - Zone:Zone:Read

**Run Setup:**
```bash
ansible-playbook setup-dns01-cloudflare.yml -i inventory/hosts.yml \
  -e cloudflare_api_token=YOUR_TOKEN
```

### 2. Route53 (AWS)

**Create IAM Policy:**
```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": "route53:GetChange",
      "Resource": "arn:aws:route53:::change/*"
    },
    {
      "Effect": "Allow",
      "Action": [
        "route53:ChangeResourceRecordSets",
        "route53:ListResourceRecordSets"
      ],
      "Resource": "arn:aws:route53:::hostedzone/*"
    },
    {
      "Effect": "Allow",
      "Action": "route53:ListHostedZonesByName",
      "Resource": "*"
    }
  ]
}
```

**ClusterIssuer Configuration:**
```yaml
apiVersion: cert-manager.io/v1
kind: ClusterIssuer
metadata:
  name: letsencrypt-prod-dns01
spec:
  acme:
    server: https://acme-v02.api.letsencrypt.org/directory
    email: your-email@example.com
    privateKeySecretRef:
      name: letsencrypt-prod-dns01
    solvers:
    - dns01:
        route53:
          region: us-east-1
          accessKeyID: YOUR_ACCESS_KEY_ID
          secretAccessKeySecretRef:
            name: route53-credentials
            key: secret-access-key
```

### 3. Google Cloud DNS

**Create Service Account:**
```bash
gcloud iam service-accounts create cert-manager-dns01 \
  --display-name "cert-manager DNS-01 solver"

gcloud projects add-iam-policy-binding PROJECT_ID \
  --member serviceAccount:cert-manager-dns01@PROJECT_ID.iam.gserviceaccount.com \
  --role roles/dns.admin

gcloud iam service-accounts keys create key.json \
  --iam-account cert-manager-dns01@PROJECT_ID.iam.gserviceaccount.com
```

**ClusterIssuer Configuration:**
```yaml
apiVersion: cert-manager.io/v1
kind: ClusterIssuer
metadata:
  name: letsencrypt-prod-dns01
spec:
  acme:
    server: https://acme-v02.api.letsencrypt.org/directory
    email: your-email@example.com
    privateKeySecretRef:
      name: letsencrypt-prod-dns01
    solvers:
    - dns01:
        cloudDNS:
          project: YOUR_PROJECT_ID
          serviceAccountSecretRef:
            name: clouddns-dns01-solver-svc-acct
            key: key.json
```

### 4. DigitalOcean

**Get API Token:**
1. Go to https://cloud.digitalocean.com/account/api/tokens
2. Generate a Personal Access Token with write scope

**ClusterIssuer Configuration:**
```yaml
apiVersion: cert-manager.io/v1
kind: ClusterIssuer
metadata:
  name: letsencrypt-prod-dns01
spec:
  acme:
    server: https://acme-v02.api.letsencrypt.org/directory
    email: your-email@example.com
    privateKeySecretRef:
      name: letsencrypt-prod-dns01
    solvers:
    - dns01:
        digitalocean:
          tokenSecretRef:
            name: digitalocean-dns
            key: access-token
```

## Generic Setup Steps

1. **Create DNS Provider Secret:**
```bash
kubectl create secret generic dns-provider-secret \
  -n cert-manager \
  --from-literal=api-key=YOUR_API_KEY
```

2. **Update ClusterIssuer:**
```bash
kubectl apply -f - <<EOF
apiVersion: cert-manager.io/v1
kind: ClusterIssuer
metadata:
  name: letsencrypt-prod-dns01
spec:
  acme:
    server: https://acme-v02.api.letsencrypt.org/directory
    email: admin@yourdomain.com
    privateKeySecretRef:
      name: letsencrypt-prod-dns01
    solvers:
    - dns01:
        YOUR_PROVIDER:
          # Provider-specific configuration
EOF
```

3. **Update Ingress Annotations:**
```bash
kubectl annotate ingress YOUR_INGRESS \
  cert-manager.io/cluster-issuer=letsencrypt-prod-dns01 \
  --overwrite
```

4. **Monitor Certificate Generation:**
```bash
# Watch certificates
kubectl get certificates -A -w

# Check challenges
kubectl get challenges -A

# View logs
kubectl logs -n cert-manager deployment/cert-manager -f
```

## Advantages of DNS-01

1. **No Port Requirements** - Works even if port 80/443 are blocked
2. **Wildcard Certificates** - Can issue *.domain.com certificates
3. **Internal Services** - Works for non-public services
4. **Multiple Locations** - No need to route challenges to specific servers

## Troubleshooting

### Check DNS propagation:
```bash
dig TXT _acme-challenge.yourdomain.com
```

### View challenge details:
```bash
kubectl describe challenge CHALLENGE_NAME -n NAMESPACE
```

### Common Issues:
- **Invalid API credentials** - Verify token/key permissions
- **DNS propagation delay** - Wait 2-5 minutes for DNS updates
- **Rate limits** - Use staging issuer for testing

## Switching from HTTP-01 to DNS-01

1. Delete existing certificates:
```bash
kubectl delete certificate --all -A
```

2. Update ingress annotations:
```bash
kubectl annotate ingress YOUR_INGRESS \
  cert-manager.io/cluster-issuer=letsencrypt-prod-dns01 \
  --overwrite
```

3. Certificates will be automatically recreated using DNS-01