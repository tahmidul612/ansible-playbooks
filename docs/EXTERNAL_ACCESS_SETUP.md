# External Access Configuration

This document explains how external access is configured for applications deployed on this Kubernetes cluster.

## Architecture Overview

The cluster uses a combination of **MetalLB + nginx-ingress with hostNetwork** to provide external access:

1. **MetalLB**: Assigns public IP addresses to LoadBalancer services
2. **nginx-ingress**: Routes HTTP/HTTPS traffic to applications based on domain names
3. **hostNetwork**: nginx-ingress runs directly on the host network (ports 80/443)

## How It Works

```
Internet → DNS Resolution → Public IP (Node) → nginx-ingress (hostNetwork) → Application Pods
```

### Traffic Flow
1. DNS resolves `doc-director.aibuddy.tahmidul612.com` to a public IP
2. Traffic hits the public IP on ports 80/443
3. nginx-ingress (running with hostNetwork) receives the traffic directly
4. nginx-ingress routes traffic based on the `Host` header to the correct service
5. Service load balances across multiple application pods

## Node Selection Logic

The ansible playbooks automatically determine which node should host nginx-ingress based on the `hosted_domains` configuration in host_vars:

- **docChain2**: Hosts `doc-director.aibuddy.tahmidul612.com` (public IP: 4.205.196.17)
- **docChain3**: Hosts `api.doc-director.aibuddy.tahmidul612.com` (public IP: 52.138.60.243)

## DNS Configuration

**IMPORTANT**: You must update your DNS records to point domains to the correct public IPs:

```
doc-director.aibuddy.tahmidul612.com → 4.205.196.17 (docChain2)
api.doc-director.aibuddy.tahmidul612.com → 52.138.60.243 (docChain3)
```

## Load Balancing

This setup provides multiple levels of load balancing:

1. **MetalLB**: Can assign different public IPs to different services
2. **nginx-ingress**: Load balances across multiple nginx-ingress replicas (if deployed)
3. **Kubernetes Services**: Load balance across multiple application pods
4. **Application**: Multiple replicas handle increased traffic

## Scaling Your Application

To scale your application:

1. **Scale pods**: `kubectl scale deployment doc-director --replicas=5`
2. **Horizontal Pod Autoscaler**: Already configured (3-20 replicas based on CPU/memory)
3. **Add more nodes**: New nodes automatically join the cluster
4. **Multiple nginx-ingress**: Can run nginx-ingress on multiple nodes for HA

## Configuration Files

### Key Variables (inventory/group_vars/all.yml)
```yaml
# MetalLB configuration
metallb_enabled: true
use_public_ips: true

# nginx-ingress configuration  
nginx_ingress_enabled: true
nginx_ingress_host_network: true
```

### Host-specific Configuration (inventory/host_vars/)
```yaml
# docChain2.yml
public_ip: "4.205.196.17"
hosted_domains:
  - doc-director.aibuddy.tahmidul612.com

# docChain3.yml  
public_ip: "52.138.60.243"
hosted_domains:
  - api.doc-director.aibuddy.tahmidul612.com
```

## Troubleshooting

### Website not accessible
1. Check DNS resolution: `nslookup doc-director.aibuddy.tahmidul612.com`
2. Verify nginx-ingress pod: `kubectl get pods -n ingress-nginx`
3. Check ingress configuration: `kubectl get ingress -n doc-director`
4. Test internal connectivity: `kubectl port-forward svc/doc-director 8080:80`

### nginx-ingress on wrong node
1. Check node selection: Look for "nginx-ingress will be deployed on" in ansible output
2. Update hosted_domains in host_vars if needed
3. Redeploy: `ansible-playbook -i inventory/hosts.yml playbooks/bootstrap-cluster.yml`

### Certificate issues
1. Check cert-manager: `kubectl get certificates -n doc-director`
2. Check certificate status: `kubectl describe certificate doc-director-tls -n doc-director`
3. Check Let's Encrypt rate limits

### Webhook timeout/connection refused errors
If you encounter webhook validation errors during deployment:
1. Run the webhook fix script: `./scripts/fix-webhook-issues.sh`
2. Retry your deployment
3. This is a known issue with admission webhooks in Kubernetes

## Security Considerations

1. **Firewall**: Ensure ports 80/443 are open on the nodes hosting nginx-ingress
2. **TLS**: All traffic is automatically redirected to HTTPS
3. **Network Policies**: Consider implementing Kubernetes Network Policies
4. **DDoS Protection**: Consider using Cloudflare or similar services

## High Availability

For production deployments, consider:

1. **Multiple nginx-ingress instances**: Deploy on multiple nodes
2. **External load balancer**: Use cloud provider load balancer in front of nodes
3. **Geographic distribution**: Deploy clusters in multiple regions
4. **Monitoring**: Implement monitoring and alerting for ingress controllers