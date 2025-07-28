# Cloud-Agnostic Production Kubernetes Cluster

This Ansible project provisions a production-ready, cloud-agnostic Kubernetes cluster on existing Azure VMs using kubeadm, with MetalLB load balancing, cert-manager for TLS automation, and nginx-ingress for HTTP routing.

> **🚀 Complete Rewrite**: This project has been completely rewritten with a cloud-agnostic architecture, eliminating all deprecated components and focusing on production-ready deployment patterns.

## Architecture Overview

- **Container Runtime**: Docker with cri-dockerd (no containerd dependency)
- **Kubernetes**: kubeadm-based cluster initialization with proper role separation
- **Networking**: Tailscale for inter-node connectivity, Calico CNI for pod networking
- **Load Balancing**: MetalLB for external LoadBalancer services (no cloud provider dependency)
- **Ingress**: NGINX Ingress Controller with MetalLB integration
- **TLS**: cert-manager with Let's Encrypt ACME for automatic certificate management
- **DNS**: Manual Cloudflare DNS management ([see setup guide](docs/cloudflare-setup.md))
- **CI/CD Ready**: Pre-configured RBAC and networking for GitHub workflows

## Prerequisites

- **Ansible**: 2.9+ with `kubernetes.core` collection
- **Python**: 3.8+ with required modules
- **Infrastructure**: Existing Azure VMs (or any cloud VMs) with SSH access
- **Networking**: Tailscale account and auth key for inter-node connectivity
- **DNS**: Cloudflare account for domain management

## Project Structure

```text
ansible-playbooks/
├── docs/
│   └── cloudflare-setup.md          # DNS configuration guide
├── inventory/
│   ├── group_vars/
│   │   ├── all.yml                  # Global cluster configuration
│   │   ├── k8s_master.yml           # Master node specific settings
│   │   └── k8s_workers.yml          # Worker node specific settings
│   ├── host_vars/
│   │   ├── docChain1.yml            # Master node host configuration
│   │   ├── docChain2.yml            # Worker node 1 configuration
│   │   └── docChain3.yml            # Worker node 2 configuration
│   └── hosts.yml                    # Main inventory file
├── playbooks/
│   ├── site.yml                     # Main orchestration playbook
│   ├── bootstrap-cluster.yml        # Complete cluster bootstrap
│   ├── deploy-applications.yml      # Apps with RBAC + ingress
│   ├── validate.yml                 # Cluster validation
│   ├── health_check.yml             # Health monitoring
│   ├── repair.yml                   # Component repair
│   ├── reset.yml                    # Cluster reset
│   └── smoke_test.yml               # Functional testing
├── roles/
│   ├── k8s_prerequisites/           # System preparation
│   ├── k8s_common/                  # Docker + cri-dockerd + kubeadm
│   ├── k8s_master/                  # Cluster initialization
│   ├── k8s_worker/                  # Node joining
│   ├── metallb/                     # Load balancer (rewritten)
│   ├── cert_manager/                # Certificate management (new)
│   ├── nginx_ingress/               # Ingress controller (new)
│   ├── domain_ingress/              # Per-domain TLS patterns (new)
│   ├── tailscale/                   # Inter-node networking
│   ├── docker/                      # Container runtime
│   ├── discover_ip/                 # IP discovery utility
│   ├── helm/                        # Package manager
│   ├── cluster_health/              # Health monitoring utility
│   └── cluster_cleanup/             # Cleanup utility
├── scripts/
│   ├── manual-k8s-cleanup.sh        # Manual cleanup script
│   └── validate-playbooks.sh        # Playbook validation
├── ansible.cfg                      # Ansible configuration
└── README.md                        # This file
```

## What Changed (Recent Commits)

Based on git history, this project underwent a complete architectural rewrite:

1. **`6c43e8f`** - Massive cleanup: Removed 52 deprecated files and 6,744 lines of old code
2. **`cfd594a`** - Added comprehensive documentation with Cloudflare setup guide
3. **`afd5b66`** - Created new production deployment playbooks with proper RBAC
4. **`164e1ca`** - Built production-ready roles replacing old monolithic approaches
5. **`7201f5f`** - Established cloud-agnostic inventory structure with group/host vars

## Quick Start

### 1. Configure Your Infrastructure

Update `inventory/hosts.yml` with your actual VM hostnames/IPs:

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
              k8s_master: true
              k8s_worker: false
        k8s_workers:
          hosts:
            your-worker-vm-1:
              ansible_host: your-worker-vm-1
              ansible_user: adminuser
              k8s_master: false
              k8s_worker: true
            your-worker-vm-2:
              ansible_host: your-worker-vm-2
              ansible_user: adminuser
              k8s_master: false
              k8s_worker: true
```

### 2. Configure Global Settings

Update `inventory/group_vars/all.yml`:

```yaml
# Essential configuration
base_domain: "yourdomain.com"           # Your domain for applications
acme_email: "admin@yourdomain.com"      # Email for Let's Encrypt

# Container runtime (Docker + cri-dockerd)
container_runtime: docker
cri_socket: "unix:///var/run/cri-dockerd.sock"

# Tailscale for inter-node networking
tailscale_authkey: "{{ lookup('env', 'TAILSCALE_AUTHKEY') }}"
```

### 3. Configure Host-Specific Settings

Update `inventory/host_vars/` files with actual public IPs:

```yaml
# inventory/host_vars/your-master-vm.yml
public_ip: "203.0.113.10"  # Your VM's actual public IP
hosted_domains:
  - k8s-dashboard.yourdomain.com

# inventory/host_vars/your-worker-vm-1.yml  
public_ip: "203.0.113.11"  # Your VM's actual public IP
hosted_domains:
  - doc-director.yourdomain.com

# inventory/host_vars/your-worker-vm-2.yml
public_ip: "203.0.113.12"  # Your VM's actual public IP
hosted_domains:
  - api.doc-director.yourdomain.com
```

### 4. Set Environment Variables

```bash
# Required: Tailscale authentication
export TAILSCALE_AUTHKEY="tskey-auth-YOUR-KEY-HERE"

# Optional: Override defaults
export ANSIBLE_HOST_KEY_CHECKING=False
```

## Deployment

### Complete Production Deployment

```bash
# One-command full deployment (recommended)
ansible-playbook -i inventory/hosts.yml playbooks/site.yml

# This orchestrates:
# 1. bootstrap-cluster.yml  - Full cluster setup
# 2. deploy-applications.yml - Apps with RBAC + ingress  
# 3. validate.yml           - Cluster validation
```

### Step-by-Step Deployment

```bash
# 1. Bootstrap the complete cluster
ansible-playbook -i inventory/hosts.yml playbooks/bootstrap-cluster.yml

# 2. Deploy applications with proper RBAC
ansible-playbook -i inventory/hosts.yml playbooks/deploy-applications.yml

# 3. Validate everything is working
ansible-playbook -i inventory/hosts.yml playbooks/validate.yml
```

### Individual Component Deployment

```bash
# Bootstrap cluster only (without applications)
ansible-playbook -i inventory/hosts.yml playbooks/bootstrap-cluster.yml

# Applications only (cluster must exist)
ansible-playbook -i inventory/hosts.yml playbooks/deploy-applications.yml
```

## DNS Configuration

**⚠️ Important**: Before deployment, configure your DNS records in Cloudflare:

1. **Read the guide**: [Cloudflare DNS Setup](docs/cloudflare-setup.md)
2. **Create A records** pointing your domains to VM public IPs
3. **Disable proxy** (gray cloud, not orange) for cert-manager to work
4. **Verify DNS resolution** before running Ansible

Example DNS records:

```text
doc-director.yourdomain.com     A    203.0.113.11    (DNS only)
api.doc-director.yourdomain.com A    203.0.113.12    (DNS only)
```

## Operational Commands

### Health Monitoring

```bash
# Check cluster health
ansible-playbook -i inventory/hosts.yml playbooks/health_check.yml

# Check specific components
ansible-playbook -i inventory/hosts.yml playbooks/health_check.yml --tags docker
ansible-playbook -i inventory/hosts.yml playbooks/health_check.yml --tags kubernetes
```

### Component Repair

```bash
# Auto-detect and repair issues
ansible-playbook -i inventory/hosts.yml playbooks/repair.yml

# Force repair specific components
ansible-playbook -i inventory/hosts.yml playbooks/repair.yml -e force_repair_docker=true
```

### Testing and Validation

```bash
# Comprehensive cluster validation
ansible-playbook -i inventory/hosts.yml playbooks/validate.yml

# Run functional smoke tests
ansible-playbook -i inventory/hosts.yml playbooks/smoke_test.yml

# Keep test workloads for debugging
ansible-playbook -i inventory/hosts.yml playbooks/smoke_test.yml -e cleanup_smoke_test=false
```

### Cluster Reset

```bash
# Reset entire cluster (DESTRUCTIVE)
ansible-playbook -i inventory/hosts.yml playbooks/reset.yml -e confirm_reset=true

# Reset with additional cleanup
ansible-playbook -i inventory/hosts.yml playbooks/reset.yml \
  -e confirm_reset=true \
  -e reset_docker=true \
  -e reset_tailscale=true
```

## Architecture Deep Dive

### Deployment Flow

The new architecture follows a clear separation of concerns:

1. **`bootstrap-cluster.yml`**:
   - Sets up Tailscale networking between nodes
   - Configures system prerequisites (swap, kernel modules, firewall)
   - Installs Docker + cri-dockerd container runtime
   - Initializes Kubernetes master with kubeadm
   - Joins worker nodes to the cluster
   - Deploys MetalLB for LoadBalancer services
   - Installs cert-manager for automatic TLS
   - Sets up NGINX Ingress Controller

2. **`deploy-applications.yml`**:
   - Creates application namespaces (doc-director, doc-chain-backend)
   - Sets up RBAC with ServiceAccounts and ClusterRoles
   - Configures GitHub Container Registry secrets
   - Creates per-domain Ingress resources with automatic TLS
   - Applies NetworkPolicies for namespace isolation

3. **`validate.yml`**:
   - Validates cluster components are healthy
   - Tests DNS resolution and networking
   - Verifies certificates are properly issued
   - Generates validation reports

### Key Design Principles

- **Cloud-Agnostic**: No cloud provider dependencies (Azure, AWS, GCP agnostic)
- **Container Runtime**: Docker + cri-dockerd (avoiding containerd complexity)
- **Networking**: Tailscale for secure inter-node communication
- **Load Balancing**: MetalLB instead of cloud provider load balancers
- **TLS**: Automated Let's Encrypt certificates via cert-manager
- **DNS**: Manual Cloudflare management (predictable, no API dependencies)
- **CI/CD Ready**: Pre-configured for GitHub workflow integration

### Role Separation

- **`k8s_prerequisites`**: System-level setup (kernel, firewall, swap)
- **`k8s_common`**: Common components (Docker, cri-dockerd, kubeadm)
- **`k8s_master`**: Cluster initialization and CNI deployment
- **`k8s_worker`**: Node joining and labeling
- **`metallb`**: Load balancer with automatic IP pool detection
- **`cert_manager`**: Helm-based cert-manager with ACME ClusterIssuers
- **`nginx_ingress`**: NGINX controller with MetalLB integration
- **`domain_ingress`**: Reusable per-domain ingress + TLS pattern

## GitHub CI/CD Integration

This cluster is specifically designed to work with your existing GitHub workflows:

### Compatibility with `doc-chain-ai-new`

- **Namespace**: `doc-director` pre-created
- **RBAC**: Proper ServiceAccount and ClusterRole permissions
- **Ingress**: Automatic TLS with `doc-director.yourdomain.com`
- **Registry**: GitHub Container Registry secrets configured

### Compatibility with `Doc_Chain_Backend`

- **Namespace**: `doc-chain-backend` pre-created  
- **RBAC**: API server access permissions
- **Ingress**: WebSocket support with `api.doc-director.yourdomain.com`
- **Network**: Pod-to-pod communication allowed

### Deployment Pattern

Your GitHub workflows can deploy directly:

```yaml
# In your GitHub workflow
- name: Deploy with Helm
  run: |
    helm upgrade --install doc-director ./helm/doc-director \
      --namespace doc-director \
      --set image.tag=${{ github.sha }}
```

The cluster provides:

- ✅ Pre-configured namespaces
- ✅ RBAC permissions for Helm
- ✅ Automatic TLS certificates
- ✅ LoadBalancer ingress
- ✅ Network policies

## Troubleshooting

### DNS Issues

```bash
# Test DNS resolution
nslookup doc-director.yourdomain.com
dig doc-director.yourdomain.com A

# Check Cloudflare settings
# Ensure gray cloud (DNS only) not orange (proxied)
```

### Certificate Issues

```bash
# Check cert-manager status
kubectl get clusterissuer
kubectl describe clusterissuer letsencrypt-prod

# Check certificate status
kubectl get certificates -A
kubectl describe certificate doc-director-tls -n doc-director
```

### Load Balancer Issues

```bash
# Check MetalLB status
kubectl get pods -n metallb-system
kubectl get ipaddresspool -n metallb-system

# Check NGINX Ingress
kubectl get svc -n ingress-nginx
kubectl get pods -n ingress-nginx
```

### Debug Mode

```bash
# Verbose output
ansible-playbook -i inventory/hosts.yml playbooks/site.yml -vvv

# Check specific host
ansible-playbook -i inventory/hosts.yml playbooks/site.yml --limit=docChain1

# Dry run
ansible-playbook -i inventory/hosts.yml playbooks/site.yml --check
```

## Production Considerations

### Security

- **Ansible Vault**: Encrypt sensitive variables

  ```bash
  ansible-vault encrypt_string 'tskey-auth-xxx' --name 'tailscale_authkey'
  ```

- **Firewall**: Only expose necessary ports (80, 443, 22)
- **Updates**: Keep cluster components updated
- **RBAC**: Principle of least privilege (already configured)

### Monitoring

- **Logs**: Application logs via `kubectl logs`
- **Metrics**: Consider Prometheus + Grafana deployment
- **Alerts**: Set up monitoring for certificate expiration
- **Health**: Use the built-in health check playbooks

### Scalability

- **Add Workers**: Add new hosts to inventory and re-run bootstrap
- **Load Distribution**: Use multiple A records for DNS load balancing
- **Resource Limits**: Configure appropriate CPU/memory limits

## Documentation

- **[Cloudflare Setup Guide](docs/cloudflare-setup.md)** - Essential DNS configuration
- **Git History**: See commits for detailed change log
- **Role Documentation**: Each role has inline documentation

## Contributing

1. **Test locally**: Use the validation playbooks
2. **Check idempotency**: Ensure roles can be re-run safely
3. **Update docs**: Keep README and role docs current
4. **Atomic commits**: Follow conventional commit messages

---

**This project represents a complete architectural rewrite focused on production readiness, cloud-agnostic deployment, and seamless CI/CD integration.** 🚀
