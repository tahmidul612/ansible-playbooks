# Ansible Kubernetes Deployment

This project provides a comprehensive set of Ansible playbooks and roles to deploy a production-ready, self-healing Kubernetes cluster on Azure VMs with Docker as the container runtime and Tailscale for secure networking.

## Features

- **Idempotent Installation**: Automatically detects and repairs unhealthy components
- **Health Checks**: Built-in health monitoring for Docker, Tailscale, and Kubernetes
- **Self-Healing**: Automatic cleanup and reinstallation of failed components
- **Modular Design**: Separate roles for each component with cleanup capabilities
- **Validation**: Comprehensive validation and smoke testing playbooks
- **Error Handling**: Robust retry logic and error recovery
- **Helm Integration**: Automatic Helm installation with Kubernetes deployment
- **Dashboard Support**: Optional Kubernetes Dashboard with secure token-based access

## Prerequisites

- Ansible 2.9+
- Python 3.6+
- Azure VMs running Ubuntu 20.04 or 22.04
- SSH access to VMs from control machine
- Tailscale account and auth key

## Project Structure

```text
.
├── ansible.cfg
├── inventory/
│   ├── group_vars/
│   │   ├── all.yml              # Global configuration
│   │   ├── k8s_master.yml
│   │   └── k8s_workers.yml
│   └── hosts.yml
├── playbooks/
│   ├── site.yml                 # Main deployment playbook
│   ├── health_check.yml         # Component health checks
│   ├── repair.yml               # Repair unhealthy components
│   ├── reset.yml                # Complete cluster reset
│   ├── validate.yml             # Cluster validation tests
│   ├── smoke_test.yml           # Functional smoke tests
│   └── deploy_apps.yml
├── roles/
│   ├── common/                  # Common system setup
│   ├── docker/                  # Docker & cri-dockerd installation
│   ├── kubernetes/              # Kubernetes cluster setup
│   ├── helm/                    # Helm package manager
│   ├── k8s_dashboard/           # Kubernetes Dashboard
│   ├── tailscale/               # Tailscale VPN networking
│   ├── cluster_health/          # Consolidated health checks
│   ├── cluster_cleanup/         # Consolidated cleanup operations
│   └── ingress_system/          # Nginx Ingress & cert-manager
├── docs/                        # Documentation
│   ├── refactored-architecture.md
│   ├── dashboard-installation.md
│   └── dashboard-domain-access.md
└── templates/
```

**🎯 Recent Refactoring**: The project has been refactored with consolidated roles for better maintainability. See [Refactored Architecture](docs/refactored-architecture.md) for details.

## Configuration

### 1. Configure Inventory

Update `inventory/hosts.yml` with your VM hostnames:

```yaml
k8s_master:
  hosts:
    docChain1:
      ansible_host: docChain1
      ansible_user: adminuser
k8s_workers:
  hosts:
    docChain2:
      ansible_host: docChain2
      ansible_user: adminuser
```

### 2. Configure Tailscale

Set your Tailscale auth key as an environment variable:

```bash
export TAILSCALE_AUTHKEY="tskey-auth-YOUR-KEY-HERE"
```

Or update the default in `inventory/group_vars/all.yml`.

### 3. Global Configuration

Review and update `inventory/group_vars/all.yml` for:

- Kubernetes version
- Network configuration  
- Retry settings
- Cleanup behavior
- Helm installation settings
- Dashboard configuration

## Usage

### Deploy Kubernetes Cluster

```bash
# Full deployment with all components
ansible-playbook playbooks/site.yml

# Deploy specific components
ansible-playbook playbooks/site.yml --tags docker
ansible-playbook playbooks/site.yml --tags tailscale
ansible-playbook playbooks/site.yml --tags kubernetes
ansible-playbook playbooks/site.yml --tags helm

# Skip Helm installation
ansible-playbook playbooks/site.yml -e install_helm=false
```

### Health Checks

```bash
# Check health of all components
ansible-playbook playbooks/health_check.yml

# Check specific component
ansible-playbook playbooks/health_check.yml --tags docker
```

### Repair Unhealthy Components

```bash
# Auto-detect and repair unhealthy components
ansible-playbook playbooks/repair.yml

# Force repair specific components
ansible-playbook playbooks/repair.yml -e force_repair_docker=true
ansible-playbook playbooks/repair.yml -e force_repair_kubernetes=true
```

### Validation and Testing

```bash
# Run cluster validation tests
ansible-playbook playbooks/validate.yml

# Run smoke tests (creates test workloads)
ansible-playbook playbooks/smoke_test.yml

# Keep test resources for debugging
ansible-playbook playbooks/smoke_test.yml -e cleanup_smoke_test=false
```

### Kubernetes Dashboard

```bash
# Install Kubernetes Dashboard
ansible-playbook playbooks/install_dashboard.yml

# Or use the deploy script
./deploy.sh install-dashboard

# Setup Dashboard with subdomain access (Cloudflare DNS)
./deploy.sh setup-dashboard-domain --domain dashboard.yourdomain.com --email admin@yourdomain.com
```

**📚 Documentation:**

- [Dashboard Installation Guide](docs/dashboard-installation.md) - Complete installation instructions
- [Dashboard Domain Access Setup](docs/dashboard-domain-access.md) - Subdomain configuration with Cloudflare

### Reset Cluster

```bash
# Reset Kubernetes only (default)
ansible-playbook playbooks/reset.yml -e confirm_reset=true

# Reset all components
ansible-playbook playbooks/reset.yml -e confirm_reset=true -e reset_docker=true -e reset_tailscale=true

# Reset with system reboot
ansible-playbook playbooks/reset.yml -e confirm_reset=true -e reset_reboot=true
```

## How It Works

### Idempotent Installation

1. **Health Check**: Each role starts by checking component health
2. **Cleanup**: If unhealthy, performs complete cleanup
3. **Installation**: Fresh installation of the component
4. **Verification**: Post-installation health validation

### Dynamic IP Discovery

- Uses `tailscale ip -4` to discover node IPs dynamically
- No manual IP configuration required
- Supports nodes across different networks

### Self-Healing Capabilities

- Automatic detection of failed components
- Complete cleanup before reinstallation
- Retry logic for transient failures
- Graceful error handling

## Troubleshooting

### Common Issues

1. **Health Check Failures**

   ```bash
   ansible-playbook playbooks/health_check.yml -v
   ```

2. **Component Repair**

   ```bash
   ansible-playbook playbooks/repair.yml -e repair_batch_size=1 -v
   ```

3. **Force Cleanup**

   ```bash
   ansible-playbook playbooks/reset.yml -e confirm_reset=true --tags docker
   ```

### Debug Mode

```bash
# Run with increased verbosity
ansible-playbook playbooks/site.yml -vvv

# Dry run
ansible-playbook playbooks/site.yml --check
```

## Security

- Use Ansible Vault for sensitive data:

  ```bash
  ansible-vault encrypt_string 'your-secret-key' --name 'tailscale_authkey'
  ```

- Review security groups and firewall rules
- Keep components updated

## Monitoring

- Deploy Prometheus and Grafana for monitoring
- Use EFK stack for centralized logging
- Enable Kubernetes audit logging

## Documentation

This project includes comprehensive documentation in the `docs/` directory:

### Architecture Documentation

- [Refactored Architecture](docs/refactored-architecture.md) - **NEW**: Detailed guide to the consolidated roles and improved structure

### Core Documentation

- [Dashboard Installation Guide](docs/dashboard-installation.md) - Complete Dashboard setup with authentication
- [Dashboard Domain Access](docs/dashboard-domain-access.md) - Subdomain configuration with Cloudflare DNS

### Additional Resources

- [Troubleshooting Guide](docs/troubleshooting.md) - Common issues and solutions
- [Health Check Documentation](docs/health-checks.md) - Component monitoring and validation
- [Security Best Practices](docs/security.md) - Production deployment recommendations

## Contributing

1. Test changes in a development environment
2. Run health checks and validation
3. Update documentation
4. Submit pull request

## License

This project is licensed under the MIT License.
