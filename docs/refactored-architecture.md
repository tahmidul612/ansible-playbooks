# Refactored Ansible Architecture

## Overview

The Ansible project has been refactored to be more manageable, lean, and idempotent while retaining all necessary functionality to handle the edge cases encountered during the Kubernetes deployment with nginx ingress and Let's Encrypt integration.

## Consolidated Roles

### 1. cluster_health

**Purpose**: Unified health checking for all cluster components  
**Replaces**: `docker_health_check`, `tailscale_health_check`, `kubernetes_health_check`, `helm_health_check`

**Key Features**:
- Consolidated health reporting with structured output
- Configurable component checks via variables
- Detailed health metrics for troubleshooting
- Support for master/worker node differentiation
- Ingress system health checks for advanced deployments

**Configuration Variables** (see `roles/cluster_health/defaults/main.yml`):
- `check_docker`: Enable Docker health checks (default: true)
- `check_tailscale`: Enable Tailscale health checks (default: true)
- `check_kubernetes`: Enable Kubernetes health checks (default: true)
- `check_helm`: Enable Helm health checks (default: true)
- `check_ingress_system`: Enable ingress system health checks (default: false)

**Usage**:
```yaml
- name: Run health checks
  ansible.builtin.include_role:
    name: cluster_health
  vars:
    check_helm: "{{ k8s_master | default(false) }}"
    check_ingress_system: "{{ k8s_master | default(false) and enable_ingress | default(false) }}"
```

### 2. cluster_cleanup

**Purpose**: Complete cleanup of all cluster components  
**Replaces**: `docker_cleanup`, `tailscale_cleanup`, `kubernetes_cleanup`, `helm_cleanup`

**Key Features**:
- Selective component cleanup via variables
- Safe cleanup with confirmation mechanisms
- Comprehensive removal of packages, configs, and data
- Network interface and iptables cleanup
- User directory cleanup across all users

**Configuration Variables** (see `roles/cluster_cleanup/defaults/main.yml`):
- `cleanup_docker`: Enable Docker cleanup (default: true)
- `cleanup_tailscale`: Enable Tailscale cleanup (default: false)
- `cleanup_kubernetes`: Enable Kubernetes cleanup (default: true)
- `cleanup_helm`: Enable Helm cleanup (default: true)
- `cleanup_dashboard`: Enable Dashboard cleanup (default: true)
- `cleanup_ingress_system`: Enable ingress system cleanup (default: true)

**Usage**:
```yaml
- name: Clean up cluster
  ansible.builtin.include_role:
    name: cluster_cleanup
  vars:
    cleanup_docker: true
    cleanup_kubernetes: true
    cleanup_tailscale: false
```

### 3. ingress_system

**Purpose**: Complete ingress system setup including nginx, cert-manager, and configuration  
**Replaces**: `nginx_ingress`, `cert_manager`, `dashboard_ingress`

**Key Features**:
- Integrated nginx ingress controller installation
- cert-manager setup with DNS fixes for Azure VM connectivity
- Let's Encrypt ClusterIssuer configuration (staging and production)
- Dashboard ingress configuration with proper annotations
- Comprehensive access guides and troubleshooting documentation
- Host networking configuration for direct port 80/443 access

**Configuration Variables** (see `roles/ingress_system/defaults/main.yml`):
- `enable_cert_manager`: Enable cert-manager installation (default: true)
- `nginx_ingress_host_network`: Use host networking for direct access (default: true)
- `enable_letsencrypt`: Enable Let's Encrypt certificates (default: false)
- `configure_dashboard_ingress`: Configure dashboard ingress (default: false)
- `dashboard_domain`: Domain for dashboard access
- `letsencrypt_email`: Email for Let's Encrypt registration

**Usage**:
```yaml
- name: Setup ingress system
  ansible.builtin.include_role:
    name: ingress_system
  vars:
    dashboard_domain: "aibuddy-k8s.tahmidul612.com"
    letsencrypt_email: "admin@tahmidul612.com"
    enable_letsencrypt: true
    configure_dashboard_ingress: true
```

## Updated Playbooks

### playbooks/health_check.yml
- Now uses `cluster_health` role for unified health checking
- Simplified cluster-wide health summary
- Better health status reporting

### playbooks/reset.yml
- Uses `cluster_cleanup` role for comprehensive cleanup
- Maintains selective cleanup capabilities
- Preserves safety mechanisms and confirmations

### playbooks/site.yml
- Updated validation to use `cluster_health` role
- Maintains all existing functionality

## Removed Redundancies

The following individual roles have been removed as they are now consolidated:

**Health Check Roles**:
- `docker_health_check` → `cluster_health`
- `tailscale_health_check` → `cluster_health`
- `kubernetes_health_check` → `cluster_health`
- `helm_health_check` → `cluster_health`

**Cleanup Roles**:
- `docker_cleanup` → `cluster_cleanup`
- `tailscale_cleanup` → `cluster_cleanup`
- `kubernetes_cleanup` → `cluster_cleanup`
- `helm_cleanup` → `cluster_cleanup`

**Ingress Roles**:
- `nginx_ingress` → `ingress_system`
- `cert_manager` → `ingress_system`
- `dashboard_ingress` → `ingress_system`

## Edge Cases Handled

The refactored architecture maintains handling for all edge cases encountered:

### 1. Docker/CRI Conflicts
- Fixed template syntax issues in health checks
- Proper CRI socket detection and validation
- Resolution of multiple CRI endpoint conflicts

### 2. Kubernetes Networking
- CNI connectivity validation
- Inter-node communication testing
- Network interface cleanup

### 3. Let's Encrypt Integration
- cert-manager DNS connectivity fixes
- Custom DNS server configuration for Azure VMs
- ACME challenge routing and validation
- Fallback to self-signed certificates

### 4. Ingress Controller Configuration
- Host networking setup for direct port access
- Node selector configuration for proper placement
- Service type management (NodePort vs LoadBalancer)

### 5. Security and Authentication
- Proper RBAC for dashboard access
- Token management and rotation
- Secure certificate handling

## Benefits of Refactored Architecture

### 1. Reduced Complexity
- **Before**: 11 individual roles for health checks and cleanup
- **After**: 3 consolidated roles with modular task files

### 2. Improved Maintainability
- Centralized configuration through comprehensive defaults
- Consistent patterns across all components
- Easier to add new components or modify existing ones

### 3. Better Idempotency
- Unified health checking ensures proper state validation
- Consistent cleanup ensures clean slate for reinstalls
- Proper error handling and retry mechanisms

### 4. Enhanced Configurability
- Rich default configurations with sensible defaults
- Easy override of specific behaviors via variables
- Environment-specific configurations supported

### 5. Comprehensive Documentation
- Auto-generated access guides
- Troubleshooting information included
- Network configuration details provided

## Migration Guide

For existing deployments, the refactored roles are backward compatible. Simply update playbook references:

**Old**:
```yaml
- ansible.builtin.include_role:
    name: docker_health_check
- ansible.builtin.include_role:
    name: tailscale_health_check
```

**New**:
```yaml
- ansible.builtin.include_role:
    name: cluster_health
```

## Configuration Examples

### Basic Health Check
```yaml
- name: Basic cluster health check
  ansible.builtin.include_role:
    name: cluster_health
```

### Master Node with Ingress
```yaml
- name: Master node health check with ingress
  ansible.builtin.include_role:
    name: cluster_health
  vars:
    check_helm: true
    check_ingress_system: true
```

### Complete Cleanup
```yaml
- name: Complete cluster reset
  ansible.builtin.include_role:
    name: cluster_cleanup
  vars:
    cleanup_kubernetes: true
    cleanup_docker: true
    cleanup_helm: true
    cleanup_dashboard: true
    cleanup_ingress_system: true
```

### Production Ingress Setup
```yaml
- name: Setup production ingress
  ansible.builtin.include_role:
    name: ingress_system
  vars:
    dashboard_domain: "k8s.example.com"
    letsencrypt_email: "admin@example.com"
    enable_letsencrypt: true
    configure_dashboard_ingress: true
    nginx_ingress_host_network: true
```

## Future Enhancements

The modular architecture makes it easy to add:
- Additional health checks for new components
- Support for different ingress controllers
- Integration with monitoring systems
- Extended certificate management options
- Multi-cluster support