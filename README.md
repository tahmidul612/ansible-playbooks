# Ansible Kubernetes Deployment

This project provides a set of Ansible playbooks and roles to deploy a production-ready Kubernetes cluster on Azure VMs.

## Prerequisites

- Ansible 2.9+
- Python 3.6+
- Azure VMs running Ubuntu 20.04 or 22.04
- SSH access to the VMs from your control machine (where you run Ansible)
- Tailscale account and auth key

## Project Structure

```text
.
├── ansible.cfg
├── inventory/
│   ├── group_vars/
│   │   ├── k8s_master.yml
│   │   └── k8s_workers.yml
│   └── hosts.yml
├── playbooks/
│   ├── deploy_apps.yml
│   ├── reset.yml
│   └── site.yml
├── roles/
│   ├── common/
│   ├── discover_ip/
│   ├── docker/
│   ├── kubernetes/
│   └── tailscale/
└── templates/
    └── my-app/
        ├── deployment.yml
        └── service.yml
```

- **ansible.cfg**: Project-specific Ansible configuration. It sets the default inventory and roles path, so you don't need to specify them on the command line.
- **inventory/**: Contains the inventory file (`hosts.yml`) and group variables.
- **playbooks/**: Contains the main playbooks for setting up, resetting, and deploying applications to the cluster.
- **roles/**: Contains the Ansible roles for each component of the cluster. The `discover_ip` role dynamically finds the Tailscale IP of each node.
- **templates/**: Contains Kubernetes manifest templates.

## Usage

1. **Configure Inventory**: Update `inventory/hosts.yml` with the SSH hostnames of your Azure VMs (e.g., `docChain1`, `docChain2`).
2. **Configure Tailscale**: Update `roles/tailscale/tasks/main.yml` with your Tailscale auth key. For production, it is highly recommended to use Ansible Vault to encrypt this secret.
3. **Deploy Cluster**: `ansible-playbook playbooks/site.yml`
4. **Deploy Applications**: `ansible-playbook playbooks/deploy_apps.yml`
5. **Reset Cluster**: `ansible-playbook playbooks/reset.yml`

## How It Works: Dynamic IP Discovery

This project is designed to work even if your Ansible control machine is not on the same Tailscale network as your cluster nodes.

1. You provide SSH hostnames in the `inventory/hosts.yml` file. Ansible uses these to connect to the nodes.
2. The `discover_ip` role runs on each node and uses the `tailscale ip -4` command to get its private Tailscale IP address.
3. This IP is stored in a variable (`internal_ip`).
4. When the `kubernetes` role runs, it uses this `internal_ip` to configure communication between the Kubernetes master and worker nodes, ensuring the cluster can form correctly.

This avoids the need to manually track and update IP addresses in your inventory.

## Security and Monitoring

- **Secrets Management**: Use Ansible Vault to encrypt sensitive data like the Tailscale auth key.
- **Monitoring**: Consider deploying Prometheus and Grafana for monitoring the cluster.
- **Logging**: Use a logging stack like EFK (Elasticsearch, Fluentd, Kibana) to collect and analyze logs.
