# Production Kubernetes Cluster Automation

This Ansible project provides comprehensive automation for deploying and managing a production-ready, cloud-agnostic Kubernetes cluster. It supports multi-node configurations with automated SSL certificate management, load balancing, and application deployment.

> **🚀 Optimized Architecture**: This project has been streamlined with consolidated roles, simplified playbook structure, and enhanced documentation for maximum maintainability and reliability.

## Architecture Overview

- **Container Runtime**: Docker with cri-dockerd (stable, production-tested)
- **Kubernetes**: kubeadm-based cluster with proper role separation
- **Networking**: Tailscale VPN for secure inter-node connectivity + Calico CNI
- **Load Balancing**: MetalLB for cloud-agnostic external LoadBalancer services
- **Ingress**: NGINX Ingress Controller with automated hostNetwork routing
- **TLS**: cert-manager with Let's Encrypt ACME (HTTP-01 & DNS-01 challenges)
- **DNS**: Cloudflare DNS management with automated resolution
- **Operations**: Integrated health checking, repair automation, and cleanup

## Prerequisites

- **Ansible**: 2.9+ with `kubernetes.core` and `community.general` collections
- **Python**: 3.8+ with required modules
- **Infrastructure**: 2-5 VMs (any cloud provider or bare metal) with SSH access
- **Networking**: Tailscale account and auth key for secure connectivity
- **DNS**: Cloudflare account for domain management (optional: other providers)

## Quick Start

### 1. Configure Infrastructure

Update `inventory/hosts.yml` with your VMs:

```yaml
---
all:
  children:
    k8s_cluster:
      children:
        k8s_master:
          hosts:
            your-master-vm:
              ansible_host: your-master-vm
              ansible_user: adminuser
        k8s_workers:
          hosts:
            your-worker-vm-1:
              ansible_host: your-worker-vm-1
              ansible_user: adminuser
            your-worker-vm-2:
              ansible_host: your-worker-vm-2
              ansible_user: adminuser
```

### 2. Configure Global Settings

Update `inventory/group_vars/all.yml`:

```yaml
# Essential configuration
base_domain: "yourdomain.com"
acme_email: "admin@yourdomain.com"

# Tailscale for secure networking
tailscale_authkey: "{{ lookup('env', 'TAILSCALE_AUTHKEY') }}"

# Container runtime
container_runtime: docker
cri_socket: "unix:///var/run/cri-dockerd.sock"
```

### 3. Configure Host Variables

Update `inventory/host_vars/` files with actual public IPs:

```yaml
# inventory/host_vars/your-master-vm.yml
public_ip: "203.0.113.10"
hosted_domains:
  - k8s-dashboard.yourdomain.com

# inventory/host_vars/your-worker-vm-1.yml  
public_ip: "203.0.113.11"
hosted_domains:
  - app1.yourdomain.com
```

### 4. Set Environment Variables

```bash
export TAILSCALE_AUTHKEY="tskey-auth-YOUR-KEY-HERE"
export ANSIBLE_HOST_KEY_CHECKING=False
```

## Deployment

### Complete Production Deployment

```bash
# One-command full deployment
ansible-playbook -i inventory/hosts.yml playbooks/site.yml

# This executes:
# 1. bootstrap-cluster.yml  - Complete cluster setup
# 2. deploy-applications.yml - Apps with RBAC and ingress  
# 3. validate.yml           - Comprehensive validation
```

### Component-Specific Deployment

```bash
# Bootstrap cluster only
ansible-playbook -i inventory/hosts.yml playbooks/bootstrap-cluster.yml

# Deploy applications only (requires existing cluster)
ansible-playbook -i inventory/hosts.yml playbooks/deploy-applications.yml

# Validate cluster health
ansible-playbook -i inventory/hosts.yml playbooks/validate.yml
```

## Project Structure

```
ansible-playbooks/
├── inventory/                     # Infrastructure configuration
│   ├── hosts.yml                 # Main inventory
│   ├── group_vars/               # Group-level variables
│   └── host_vars/                # Host-specific variables
├── playbooks/                    # Main orchestration
│   ├── site.yml                  # Master orchestrator
│   ├── bootstrap-cluster.yml     # Cluster initialization
│   ├── deploy-applications.yml   # Application deployment
│   ├── health_check.yml          # Health monitoring
│   ├── validate.yml              # Cluster validation
│   ├── repair.yml                # Automated repair
│   ├── reset.yml                 # Safe cluster reset
│   └── manage-ssl-certificates.yml # SSL lifecycle management
├── roles/                        # Modular components
│   ├── k8s_prerequisites/        # System preparation
│   ├── k8s_common/               # Common Kubernetes setup
│   ├── k8s_master/               # Master node initialization
│   ├── k8s_worker/               # Worker node joining
│   ├── docker/                   # Container runtime
│   ├── tailscale/                # VPN networking
│   ├── cert_manager/             # SSL automation
│   ├── metallb/                  # Load balancing
│   ├── nginx_ingress/            # Ingress control
│   ├── domain_ingress/           # Application ingress creation
│   ├── cluster_health/           # Health checking (consolidated)
│   ├── cluster_cleanup/          # Cleanup operations (consolidated)
│   └── coredns_config/           # DNS configuration
├── docs/                         # Documentation
│   ├── SSL_CERTIFICATE_MANAGEMENT.md
│   ├── DNS01_SETUP.md
│   ├── EXTERNAL_ACCESS_SETUP.md
│   ├── HELM_NAMESPACE_FIX.md
│   └── cloudflare-setup.md
├── scripts/                      # Utility scripts
│   └── get-cloudflare-zone-id.sh
├── archive/                      # Archived setup files
└── README.md                     # This file
```

## Operations

### Health Monitoring

```bash
# Comprehensive health check
ansible-playbook -i inventory/hosts.yml playbooks/health_check.yml

# Check specific components
ansible-playbook -i inventory/hosts.yml playbooks/health_check.yml --tags docker
ansible-playbook -i inventory/hosts.yml playbooks/health_check.yml --tags kubernetes
```

### Automated Repair

```bash
# Auto-detect and repair issues
ansible-playbook -i inventory/hosts.yml playbooks/repair.yml

# Force repair specific components
ansible-playbook -i inventory/hosts.yml playbooks/repair.yml -e force_repair_docker=true
```

### SSL Certificate Management

```bash
# Check certificate status
ansible-playbook -i inventory/hosts.yml playbooks/manage-ssl-certificates.yml

# Force certificate renewal
ansible-playbook -i inventory/hosts.yml playbooks/manage-ssl-certificates.yml -e force_renewal=true

# Clean up failed certificates
ansible-playbook -i inventory/hosts.yml playbooks/manage-ssl-certificates.yml -e cleanup_failed=true
```

### Testing and Validation

```bash
# Full cluster validation
ansible-playbook -i inventory/hosts.yml playbooks/validate.yml

# Smoke testing with temporary workloads
ansible-playbook -i inventory/hosts.yml playbooks/smoke_test.yml

# Keep test workloads for debugging
ansible-playbook -i inventory/hosts.yml playbooks/smoke_test.yml -e cleanup_smoke_test=false
```

### Cluster Reset

```bash
# Safe cluster reset (DESTRUCTIVE)
ansible-playbook -i inventory/hosts.yml playbooks/reset.yml -e confirm_reset=true

# Complete system purge (VERY DESTRUCTIVE)
ansible-playbook -i inventory/hosts.yml playbooks/purge-k8s-docker.yml -e confirm_purge=true
```

## DNS Configuration

**Critical**: Configure DNS records before deployment. See [Cloudflare Setup Guide](docs/cloudflare-setup.md) for detailed instructions.

Example DNS records:
```
app1.yourdomain.com → 203.0.113.11 (worker node public IP)
api.yourdomain.com  → 203.0.113.12 (worker node public IP)
```

⚠️ **Important**: Use "DNS only" (gray cloud) in Cloudflare, not "Proxied" (orange cloud).

## Application Integration

This cluster is designed for seamless CI/CD integration:

### Pre-configured Namespaces
- `doc-director` - Frontend applications
- `doc-chain-backend` - API backends

### RBAC & Security
- ServiceAccounts with appropriate permissions
- ClusterRoles for Helm deployments
- NetworkPolicies for namespace isolation
- GitHub Container Registry secrets

### Example GitHub Workflow Integration
```yaml
- name: Deploy Application
  run: |
    helm upgrade --install my-app ./helm/my-app \
      --namespace doc-director \
      --set image.tag=${{ github.sha }} \
      --set ingress.host=my-app.yourdomain.com
```

## Architecture Benefits

- **Cloud-Agnostic**: Runs on any VM infrastructure (Azure, AWS, GCP, bare metal)
- **Production-Ready**: Automated SSL, load balancing, health checking, and monitoring
- **Maintainable**: Consolidated roles, clear separation of concerns, comprehensive error handling
- **Secure**: Tailscale VPN, RBAC, network policies, and automated certificate management
- **Scalable**: Easy to add nodes, replicas, and applications
- **CI/CD Ready**: Pre-configured for GitHub Actions and Helm deployments

## Troubleshooting

### Common Issues

**DNS Resolution Problems**
```bash
nslookup your-app.yourdomain.com
# Should return your worker node's public IP
```

**Certificate Issues**
```bash
kubectl get certificates -A
kubectl describe certificate your-app-tls -n your-namespace
```

**Load Balancer Problems**
```bash
kubectl get svc -n ingress-nginx
kubectl get pods -n metallb-system
```

**Cluster Health Issues**
```bash
ansible-playbook -i inventory/hosts.yml playbooks/health_check.yml -vvv
```

### Debug Mode

```bash
# Verbose output
ansible-playbook -i inventory/hosts.yml playbooks/site.yml -vvv

# Check specific host
ansible-playbook -i inventory/hosts.yml playbooks/site.yml --limit=your-master-vm

# Dry run mode
ansible-playbook -i inventory/hosts.yml playbooks/site.yml --check
```

## Security Best Practices

- **Encrypt Secrets**: Use Ansible Vault for sensitive variables
- **Firewall**: Restrict access to necessary ports only (22, 80, 443)
- **Updates**: Keep cluster components updated regularly
- **Monitoring**: Implement log aggregation and alerting
- **Backups**: Regular etcd and application data backups

## Contributing

1. **Test Changes**: Use validation playbooks before committing
2. **Maintain Idempotency**: Ensure roles can be re-run safely
3. **Update Documentation**: Keep docs synchronized with code changes
4. **Follow Conventions**: Use atomic commits with conventional commit messages

## Documentation

- **[SSL Certificate Management](docs/SSL_CERTIFICATE_MANAGEMENT.md)** - Comprehensive SSL/TLS automation
- **[DNS-01 Challenge Setup](docs/DNS01_SETUP.md)** - Alternative DNS validation for certificates
- **[External Access Configuration](docs/EXTERNAL_ACCESS_SETUP.md)** - Traffic routing and load balancing
- **[Cloudflare Setup Guide](docs/cloudflare-setup.md)** - DNS configuration guide
- **[Helm Namespace Fix](docs/HELM_NAMESPACE_FIX.md)** - Common deployment issues

---

**This project represents a production-grade Kubernetes automation platform with enterprise-level reliability, security, and maintainability.** 🚀