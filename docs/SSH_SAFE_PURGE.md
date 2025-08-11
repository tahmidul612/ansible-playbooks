# SSH-Safe Purge and Cleanup Operations

This document explains the SSH connectivity protection measures implemented in the purge and cleanup operations to prevent losing remote access during system cleanup.

## Problem Statement

The original purge operations were breaking SSH connectivity by:

1. **Flushing all iptables rules** - removing SSH access rules
2. **Removing network interfaces** - potentially breaking primary connectivity
3. **Flushing routing tables** - removing default gateway routes
4. **Resetting DNS configuration** - breaking hostname resolution

## SSH Protection Measures

### 1. SSH Connection Detection

Before any network changes, the system detects:
- SSH port in use (default: 22)
- Source IP of current SSH session
- Primary network interface
- Default gateway

```bash
SSH_PORT=$(ss -tuln | grep -E ':22\s|:22$' | head -1 | sed 's/.*:\([0-9]*\).*/\1/' || echo "22")
SSH_SOURCE=$(echo "$SSH_CLIENT" | awk '{print $1}' || echo "0.0.0.0/0")
PRIMARY_IFACE=$(ip route get 8.8.8.8 | head -1 | awk '{print $5}')
DEFAULT_GW=$(ip route | grep "^default" | awk '{print $3}' | head -1)
```

### 2. iptables Rules Protection

Instead of completely flushing iptables, the system:
- Removes only Kubernetes/Docker specific rules
- Preserves SSH access rules
- Adds explicit SSH allow rules if needed

```bash
# Remove only specific rules, not all rules
iptables-save | grep -v -E 'KUBE|CALICO|FELIX|DOCKER' | iptables-restore

# Ensure SSH access is preserved
iptables -A INPUT -p tcp --dport $SSH_PORT -j ACCEPT
iptables -A INPUT -p tcp -s $SSH_SOURCE --dport $SSH_PORT -j ACCEPT
iptables -A INPUT -m state --state ESTABLISHED,RELATED -j ACCEPT
iptables -A INPUT -i lo -j ACCEPT
```

### 3. Network Interface Protection

Interface cleanup now:
- Identifies and preserves primary network interface
- Only removes container-specific interfaces (docker0, cni0, veth*, cali*)
- Uses timeout protection to prevent hanging operations
- Avoids touching the primary interface

```bash
# Safe interface removal with primary interface protection
if [ -n "$iface" ] && [ "$iface" != "$PRIMARY_IFACE" ]; then
  echo "Removing interface: $iface"
  ip link delete $iface 2>/dev/null || true
fi
```

### 4. Routing Table Protection

Route cleanup now:
- Backs up default gateway before changes
- Restores default route if accidentally removed
- Preserves primary interface routing

```bash
# Check and restore default route if needed
if ! ip route | grep -q "^default"; then
  echo "Restoring default route..."
  ip route add default via $DEFAULT_GW dev $PRIMARY_IFACE
fi
```

### 5. DNS Resolution Protection

DNS reset operations:
- Back up current DNS server before changes
- Use backed up DNS as primary during reset
- Ensure /etc/resolv.conf points to working DNS

```bash
BACKUP_DNS=$(grep nameserver /etc/resolv.conf | head -1 | awk '{print $2}' || echo "8.8.8.8")
echo "DNS=$BACKUP_DNS 1.1.1.1" >> /etc/systemd/resolved.conf
```

## Usage

### SSH-Safe Purge Operation

```bash
# Complete system purge with SSH protection
ansible-playbook -i inventory/hosts.yml playbooks/purge-k8s-docker.yml -e confirm_purge=true

# The playbook will display SSH connection details before starting:
# SSH Connection Protection Enabled:
# - SSH Port: 22
# - SSH Client: 203.0.113.100 12345 22
# - Connection: 203.0.113.100 12345 203.0.113.10 22
```

### Monitoring SSH Protection

The playbooks provide detailed logging:

```bash
Preserving SSH access on port 22 from 203.0.113.100
Preserving: Interface=eth0, Gateway=203.0.113.1, IP=203.0.113.10/24
Removing Docker/K8s bridge interfaces...
SSH connectivity preserved during iptables cleanup
SSH-safe network cleanup completed
```

## Safety Features

### 1. Pre-flight Checks
- Detects SSH connection details before starting
- Displays what will be preserved
- Confirms SSH protection is active

### 2. Timeout Protection
- Interface cleanup operations have 30-second timeouts
- Prevents hanging on problematic interfaces
- Continues with cleanup even if some operations time out

### 3. Conservative Cleanup
- Only removes known container interfaces
- Preserves unknown interfaces by default
- Limits bulk operations to prevent accidental deletions

### 4. Recovery Mechanisms
- Automatically restores routes if accidentally removed
- Falls back to safe DNS configurations
- Maintains basic connectivity rules

## Verification

After purge operations, verify SSH connectivity is preserved:

```bash
# Check SSH service status
systemctl status ssh

# Check network connectivity
ping -c 3 8.8.8.8

# Check DNS resolution
nslookup google.com

# Check iptables rules
iptables -L INPUT | grep ssh
```

## Troubleshooting

### If SSH Access is Lost

If you still lose SSH access despite protections:

1. **Physical/Console Access**: Access via cloud provider console
2. **Reboot**: Often restores basic network configuration
3. **Check logs**: `/var/log/ansible.log` for cleanup details

### Recovery Commands

```bash
# Restore basic SSH access
iptables -I INPUT 1 -p tcp --dport 22 -j ACCEPT

# Restore default route (replace with your gateway)
ip route add default via 203.0.113.1

# Restore basic DNS
echo "nameserver 8.8.8.8" > /etc/resolv.conf
```

### Prevention

- **Test first**: Run with `--check` flag on test systems
- **Screen/tmux**: Run long operations in persistent sessions
- **Monitoring**: Have alternative access methods ready
- **Backup**: Take VM snapshots before major operations

## Implementation Details

### Files Modified

1. **`playbooks/purge-k8s-docker.yml`**
   - SSH connection detection
   - SSH-safe iptables cleanup
   - SSH-safe network interface removal
   - Enhanced logging and warnings

2. **`roles/cluster_cleanup/tasks/cleanup_kubernetes.yml`**
   - SSH-safe iptables rule removal
   - SSH-safe network interface cleanup
   - Route and DNS protection

### Configuration Variables

```yaml
# SSH protection is enabled by default
# These are automatically detected:
current_ssh_port: "{{ ansible_port | default(22) }}"
current_ssh_client: "{{ ansible_env.SSH_CLIENT }}"
current_ssh_connection: "{{ ansible_env.SSH_CONNECTION }}"
```

## Best Practices

1. **Always test** cleanup operations on non-critical systems first
2. **Use console access** when available for critical operations
3. **Run in screen/tmux** to survive network interruptions
4. **Monitor logs** during operations for any warnings
5. **Have rollback plan** ready in case of issues

---

**These protections ensure that system cleanup operations can be performed safely on remote systems without losing SSH connectivity.** 🔒