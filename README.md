# Ansible Kubernetes Deployment

This project provides a set of Ansible playbooks and roles to deploy a production-ready Kubernetes cluster on Azure VMs.

## Prerequisites

- Ansible 2.9+
- Python 3.6+
- Azure VMs running Ubuntu 20.04 or 22.04
- Tailscale account and auth key

## Project Structure

```text
.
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
│   ├── docker/
│   ├── kubernetes/
│   └── tailscale/
└── templates/
    └── my-app/
        ├── deployment.yml
        └── service.yml
```

- **inventory/**: Contains the inventory file (`hosts.yml`) and group variables.
- **playbooks/**: Contains the main playbooks for setting up, resetting, and deploying applications to the cluster.
- **roles/**: Contains the Ansible roles for each component of the cluster.
- **templates/**: Contains Kubernetes manifest templates.

## Usage

1. **Configure Inventory**: Update `inventory/hosts.yml` with the Tailscale IPs of your Azure VMs.
2. **Configure Tailscale**: Update `roles/tailscale/tasks/main.yml` with your Tailscale auth key.
3. **Deploy Cluster**: `ansible-playbook -i inventory/hosts.yml playbooks/site.yml`
4. **Deploy Applications**: `ansible-playbook -i inventory/hosts.yml playbooks/deploy_apps.yml`
5. **Reset Cluster**: `ansible-playbook -i inventory/hosts.yml playbooks/reset.yml`

## Security and Monitoring

- **Secrets Management**: Use Ansible Vault to encrypt sensitive data like the Tailscale auth key.
- **Monitoring**: Consider deploying Prometheus and Grafana for monitoring the cluster.
- **Logging**: Use a logging stack like EFK (Elasticsearch, Fluentd, Kibana) to collect and analyze logs.
