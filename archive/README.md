# Archive Directory

This directory contains legacy files that were used during the initial setup and development of the Kubernetes cluster. These files are preserved for historical reference but are no longer part of the main deployment workflow.

## Contents

### One-Time Setup Files

**`deploy-cert-manager.yml`**
- Simple wrapper for cert-manager deployment
- Superseded by integrated cert-manager role in bootstrap-cluster.yml
- Kept for reference

**`setup-dns01-cloudflare.yml`**
- Cloudflare DNS-01 challenge configuration playbook
- Replaced by comprehensive cert-manager configuration with multiple challenge types
- See docs/DNS01_SETUP.md for current DNS-01 setup procedures

**`fix-calico-networking.yml`**
- One-time Calico CNI configuration fixes
- Network configuration now handled by k8s_master role automatically
- Preserved in case specific networking issues need manual resolution

### Legacy Network Fixes

**`fix-networking-simple.yml`**
- Basic networking troubleshooting playbook
- Network configuration now fully automated in bootstrap process
- Useful for debugging if network issues arise

**`fix-networking-complete.yml`**
- Comprehensive networking repair and reconfiguration
- Most functionality integrated into repair.yml and cluster_health role
- Contains advanced networking debugging procedures

## When to Use These Files

These archived files should only be used in exceptional circumstances:

1. **Manual Debugging**: If automated repair scripts fail to resolve complex issues
2. **Legacy Compatibility**: If upgrading from an older version of the cluster
3. **Reference**: Understanding the evolution of the project architecture
4. **Custom Modifications**: As templates for creating custom fix procedures

## Migration Notes

The functionality from these files has been integrated into the main project structure:

- **cert-manager** → `roles/cert_manager/` and `playbooks/bootstrap-cluster.yml`
- **DNS-01 setup** → `docs/DNS01_SETUP.md` and cert-manager role configuration
- **Network fixes** → `roles/cluster_health/` and `playbooks/repair.yml`
- **Calico configuration** → `roles/k8s_master/` automated setup

## Cleanup Policy

These files will be maintained for reference but are not actively updated. If you encounter issues that these files were designed to solve, consider:

1. Using the current automated repair procedures first
2. Updating the main roles/playbooks to handle the issue
3. Only using these archived files as a last resort

---

**Note**: These files represent the iterative development process and show how the project evolved from manual fixes to automated, production-ready procedures.