# Enhanced Kubernetes Deployment Features

This document describes the enhanced features added to the Ansible playbooks for streamlined production Kubernetes deployments.

## New Roles

### 1. MetalLB Role (`roles/metallb`)
Provides LoadBalancer support for bare-metal Kubernetes clusters with public IP access.

**Features:**
- **Public IP detection** for external LoadBalancer access  
- Automatic internal IP range detection (fallback)
- Support for multi-node public IP gathering
- Layer 2 and BGP configuration support
- Comprehensive validation and troubleshooting
- Configuration backup and reporting

**Usage:**
```bash
# Deploy with public IP detection (recommended for production)
ansible-playbook -i inventory/hosts.yml playbooks/deploy_production.yml

# Deploy with auto-detected internal IP range
ansible-playbook -i inventory/hosts.yml playbooks/site.yml --tags metallb

# Custom public IP configuration  
ansible-playbook -i inventory/hosts.yml playbooks/site.yml --tags metallb \
  -e "use_public_ips=true gather_from_all_nodes=true"

# Custom IP range configuration
ansible-playbook -i inventory/hosts.yml playbooks/site.yml --tags metallb \
  -e "metallb_ip_pools=[{name: 'production', addresses: ['192.168.1.100-192.168.1.110']}]"
```

### 2. Wildcard Certificates Role (`roles/wildcard_certs`)
Automates Let's Encrypt wildcard certificate creation and management.

**Features:**
- Multiple domain support
- Automatic ingress template generation
- Certificate validation and monitoring
- Comprehensive deployment guides

**Usage:**
```bash
# Deploy wildcard certificates
ansible-playbook -i inventory/hosts.yml playbooks/deploy_production.yml \
  -e "wildcard_domains=[{domain: 'example.com', email: 'admin@example.com', namespaces: ['default']}]"
```

### 3. Port Forwarding Role (`roles/port_forwarding`)
Provides NodePort fallback with automatic port forwarding using iptables or socat.

**Features:**
- Auto-detection of nginx ingress NodePorts
- Multiple forwarding methods (iptables, socat)
- Firewall integration (ufw, firewalld, iptables)
- Systemd service management
- Connectivity testing and validation

**Usage:**
```bash
# Enable port forwarding fallback
ansible-playbook -i inventory/hosts.yml playbooks/site.yml --tags port-forwarding \
  -e "enable_port_forwarding=true"
```

### 4. Enhanced Ingress System Role
Extended with LoadBalancer support and fallback mechanisms.

**Features:**
- LoadBalancer service type with MetalLB integration
- Automatic fallback to NodePort if LoadBalancer fails
- External IP detection and URL generation
- Enhanced configuration reporting

## New Playbooks

### 1. Production Deployment (`playbooks/deploy_production.yml`)
Comprehensive playbook for production-ready cluster deployment.

**Features:**
- Complete infrastructure stack deployment
- Integrated LoadBalancer, ingress, and certificate setup
- Automatic validation and reporting
- DNS configuration guidance

**Usage:**
```bash
ansible-playbook -i inventory/hosts.yml playbooks/deploy_production.yml \
  -e @production-config.yml
```

### 2. Quick Deploy Script (`quick-deploy.sh`)
Streamlined script for rapid production deployments.

**Features:**
- Command-line domain and email configuration
- Interactive deployment confirmation
- Comprehensive validation and error checking
- Automatic configuration file generation

**Usage:**
```bash
# Basic deployment
./quick-deploy.sh -d "example.com,api.example.com" -e "admin@example.com"

# With staging certificates
./quick-deploy.sh -d "test.com" -e "admin@test.com" --staging

# Enable port forwarding fallback
./quick-deploy.sh -d "example.com" -e "admin@example.com" --port-forwarding

# Check mode (dry run)
./quick-deploy.sh --check -d "example.com" -e "admin@example.com"
```

## Enhanced Site Playbook

The main `site.yml` playbook now includes optional infrastructure components:

```bash
# Basic cluster only
ansible-playbook -i inventory/hosts.yml playbooks/site.yml

# With MetalLB
ansible-playbook -i inventory/hosts.yml playbooks/site.yml --tags metallb \
  -e "enable_metallb=true"

# With complete ingress system
ansible-playbook -i inventory/hosts.yml playbooks/site.yml --tags ingress \
  -e "enable_ingress_system=true"

# All infrastructure components
ansible-playbook -i inventory/hosts.yml playbooks/site.yml --tags infrastructure \
  -e "enable_metallb=true enable_ingress_system=true enable_wildcard_certs=true"
```

## Configuration Examples

### Basic Production Configuration (Public IP Access)
```yaml
# production-config.yml
wildcard_domains:
  - domain: "example.com"
    email: "admin@example.com"
    namespaces: ["default", "production"]
  - domain: "api.example.com"
    email: "admin@example.com"
    namespaces: ["default"]

# MetalLB configuration for public IP access
enable_metallb: true
use_public_ips: true  # Enable public IP detection
gather_from_all_nodes: true  # Gather IPs from all nodes
metallb_ip_pool: "public-ips"

# Ingress configuration
nginx_ingress_service_type: "LoadBalancer"
enable_nodeport_fallback: true
enable_port_forwarding_fallback: false
use_staging_for_testing: false
```

### Advanced Configuration with Fallbacks
```yaml
# advanced-config.yml
wildcard_domains:
  - domain: "mycompany.com"
    email: "devops@mycompany.com"
    namespaces: ["default", "staging", "production"]

enable_metallb: true
metallb_ip_pools:
  - name: "production"
    addresses: ["192.168.1.100-192.168.1.110"]
    protocol: "layer2"

enable_port_forwarding_fallback: true
port_forwards:
  - name: "nginx-http"
    external_port: 80
    internal_port: 32555
    protocol: "tcp"
  - name: "nginx-https"
    external_port: 443
    internal_port: 30783
    protocol: "tcp"

nginx_ingress_service_type: "LoadBalancer"
enable_nodeport_fallback: true
```

## Deployment Workflow

### 1. Quick Production Setup
```bash
# One-command production deployment
./quick-deploy.sh -d "mycompany.com" -e "admin@mycompany.com"
```

### 2. Step-by-Step Deployment
```bash
# 1. Basic cluster
ansible-playbook -i inventory/hosts.yml playbooks/site.yml

# 2. Add LoadBalancer support
ansible-playbook -i inventory/hosts.yml playbooks/site.yml --tags metallb \
  -e "enable_metallb=true"

# 3. Add ingress and certificates
ansible-playbook -i inventory/hosts.yml playbooks/site.yml --tags ingress,certificates \
  -e "enable_ingress_system=true enable_wildcard_certs=true" \
  -e "wildcard_domains=[{domain: 'example.com', email: 'admin@example.com'}]"
```

### 3. Production Deployment with Custom Config
```bash
# Create configuration file
cat > my-production.yml << EOF
wildcard_domains:
  - domain: "mycompany.com"
    email: "devops@mycompany.com"
    namespaces: ["default", "production"]

enable_metallb: true
enable_port_forwarding_fallback: false
use_staging_for_testing: false
EOF

# Deploy with configuration
ansible-playbook -i inventory/hosts.yml playbooks/deploy_production.yml \
  -e @my-production.yml
```

## Post-Deployment

### Generated Files and Reports
- `~/production-deployment-report.txt` - Complete deployment summary
- `~/k8s-ingress-configs/` - Ingress configuration and guides
- `~/k8s-wildcard-certs/` - Certificate configs and ingress templates
- `~/k8s-metallb-configs/` - MetalLB configuration and validation
- `~/k8s-port-forwarding/` - Port forwarding management scripts

### Management Scripts
- `~/k8s-wildcard-certs/QUICK_REFERENCE.md` - Certificate quick reference
- `~/k8s-port-forwarding/manage-port-forwarding.sh` - Port forwarding control
- `~/k8s-metallb-configs/metallb-validation-report.txt` - MetalLB status

### DNS Configuration
After deployment, configure DNS records as shown in the deployment report:
```
A     example.com           YOUR_CLUSTER_IP
A     *.example.com         YOUR_CLUSTER_IP
```

### Testing Deployment
```bash
# Check cluster status
kubectl get nodes
kubectl get pods --all-namespaces

# Test certificates
kubectl get certificates --all-namespaces

# Test ingress connectivity
curl -I http://example.com
curl -I -k https://example.com

# Check LoadBalancer services
kubectl get services --all-namespaces --field-selector spec.type=LoadBalancer
```

## Troubleshooting

### Common Issues and Solutions

1. **MetalLB external IP pending**
   ```bash
   # Check IP pool configuration
   kubectl get ipaddresspools -n metallb-system
   
   # Check MetalLB logs
   kubectl logs -n metallb-system -l app=metallb
   ```

2. **Certificate issuance failures**
   ```bash
   # Check certificate status
   kubectl describe certificate CERT_NAME -n NAMESPACE
   
   # Check cert-manager logs
   kubectl logs -n cert-manager -l app=cert-manager
   ```

3. **Port forwarding not working**
   ```bash
   # Check management script
   ~/k8s-port-forwarding/manage-port-forwarding.sh status
   
   # Test connectivity
   ~/k8s-port-forwarding/manage-port-forwarding.sh test
   ```

4. **Ingress not accessible**
   ```bash
   # Check ingress controller
   kubectl logs -n ingress-nginx -l app.kubernetes.io/name=ingress-nginx
   
   # Check service status
   kubectl get services -n ingress-nginx
   ```

## Migration from Basic Setup

To upgrade an existing basic cluster to use the enhanced features:

```bash
# Add MetalLB to existing cluster
ansible-playbook -i inventory/hosts.yml playbooks/site.yml --tags metallb \
  -e "enable_metallb=true" --limit k8s_master

# Add ingress system
ansible-playbook -i inventory/hosts.yml playbooks/site.yml --tags ingress \
  -e "enable_ingress_system=true" --limit k8s_master

# Add wildcard certificates
ansible-playbook -i inventory/hosts.yml playbooks/site.yml --tags certificates \
  -e "enable_wildcard_certs=true" \
  -e "wildcard_domains=[{domain: 'example.com', email: 'admin@example.com'}]" \
  --limit k8s_master
```

This enhanced setup provides a production-ready Kubernetes cluster with LoadBalancer support, automatic SSL certificates, and robust fallback mechanisms for maximum reliability and ease of use.