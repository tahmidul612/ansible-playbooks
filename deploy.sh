#!/bin/bash

# Kubernetes Cluster Deployment Script
# Usage: ./deploy.sh [command] [options]

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Functions
print_usage() {
    echo "Usage: $0 [command] [options]"
    echo ""
    echo "Commands:"
    echo "  deploy           - Deploy the complete Kubernetes cluster"
    echo "  health           - Check health of all components"
    echo "  repair           - Repair unhealthy components"
    echo "  fix-cri          - Fix CRI socket conflicts (containerd vs cri-dockerd)"
    echo "  validate         - Run cluster validation tests"
    echo "  smoke-test       - Run smoke tests"
    echo "  install-dashboard - Install Kubernetes Dashboard (optional)"
    echo "  setup-dashboard-domain - Setup Dashboard with subdomain access"
    echo "  get-token        - Get Kubernetes Dashboard admin token"
    echo "  reset            - Reset the cluster (requires confirmation)"
    echo "  help             - Show this help message"
    echo ""
    echo "Options:"
    echo "  --tags       - Run specific tags (e.g., --tags docker,tailscale)"
    echo "  --verbose    - Run with verbose output"
    echo "  --check      - Run in check mode (dry run)"
    echo ""
    echo "Environment Variables:"
    echo "  TAILSCALE_AUTHKEY - Your Tailscale authentication key"
}

check_prerequisites() {
    echo -e "${YELLOW}Checking prerequisites...${NC}"
    
    # Check Ansible
    if ! command -v ansible &> /dev/null; then
        echo -e "${RED}Error: Ansible is not installed${NC}"
        exit 1
    fi
    
    # Check Python
    if ! command -v python3 &> /dev/null; then
        echo -e "${RED}Error: Python 3 is not installed${NC}"
        exit 1
    fi
    
    # Check inventory
    if [ ! -f "inventory/hosts.yml" ]; then
        echo -e "${RED}Error: inventory/hosts.yml not found${NC}"
        exit 1
    fi
    
    # Check Tailscale auth key
    if [ -z "$TAILSCALE_AUTHKEY" ]; then
        echo -e "${YELLOW}Warning: TAILSCALE_AUTHKEY environment variable not found${NC}"
        echo -e "${YELLOW}Please set TAILSCALE_AUTHKEY with your auth key${NC}"
    fi
    
    echo -e "${GREEN}Prerequisites check passed${NC}"
}

run_playbook() {
    local playbook=$1
    local extra_args="${@:2}"
    
    echo -e "${YELLOW}Running playbook: $playbook${NC}"
    ansible-playbook "playbooks/$playbook" $extra_args
}

parse_domain_args() {
    local domain=""
    local email=""
    local extra_vars=""
    
    while [[ $# -gt 0 ]]; do
        case $1 in
            --domain)
                domain="$2"
                shift 2
                ;;
            --email)
                email="$2"
                shift 2
                ;;
            --staging-certs)
                extra_vars="$extra_vars -e letsencrypt_issuer=letsencrypt-staging"
                shift
                ;;
            *)
                # Pass through other arguments
                extra_vars="$extra_vars $1"
                shift
                ;;
        esac
    done
    
    if [[ -n "$domain" ]]; then
        extra_vars="$extra_vars -e k8s_dashboard_domain=$domain"
    fi
    
    if [[ -n "$email" ]]; then
        extra_vars="$extra_vars -e letsencrypt_email=$email"
    fi
    
    echo "$extra_vars"
}

# Main script
case "$1" in
    deploy)
        check_prerequisites
        echo -e "${GREEN}Starting Kubernetes cluster deployment...${NC}"
        run_playbook "site.yml" "${@:2}"
        echo -e "${GREEN}Deployment completed!${NC}"
        ;;
        
    health)
        echo -e "${GREEN}Running health checks...${NC}"
        run_playbook "health_check.yml" "${@:2}"
        ;;
        
    repair)
        echo -e "${GREEN}Starting component repair...${NC}"
        run_playbook "repair.yml" "${@:2}"
        ;;
        
    fix-cri)
        echo -e "${GREEN}Fixing CRI socket conflict...${NC}"
        run_playbook "fix_cri_conflict.yml" "${@:2}"
        ;;
        
    validate)
        echo -e "${GREEN}Running cluster validation...${NC}"
        run_playbook "validate.yml" "${@:2}"
        ;;
        
    smoke-test)
        echo -e "${GREEN}Running smoke tests...${NC}"
        run_playbook "smoke_test.yml" "${@:2}"
        ;;
        
    install-dashboard)
        echo -e "${GREEN}Installing Kubernetes Dashboard...${NC}"
        run_playbook "install_dashboard.yml" "${@:2}"
        ;;
        
    setup-dashboard-domain)
        echo -e "${GREEN}Setting up Dashboard with subdomain access...${NC}"
        domain_args=$(parse_domain_args "${@:2}")
        run_playbook "setup_dashboard_subdomain.yml" $domain_args
        ;;
        
    get-token)
        echo -e "${GREEN}Getting Kubernetes Dashboard admin token...${NC}"
        echo ""
        echo "🔑 Dashboard Admin Token:"
        echo "----------------------------------------"
        ansible k8s_master -i inventory/hosts.yml -m shell -a "kubectl --kubeconfig=/home/{{ ansible_user }}/.kube/config -n kubernetes-dashboard create token admin-user" -b --become-user="{{ ansible_user }}" 2>/dev/null | grep -v "docChain1" | grep -v "CHANGED" | grep -v "WARNING"
        echo "----------------------------------------"
        echo ""
        echo "💡 Copy this token and paste it into the Dashboard login page"
        echo "🌐 Access Dashboard at: https://aibuddy-k8s.tahmidul612.com (after DNS configuration)"
        ;;
        
    reset)
        echo -e "${RED}WARNING: This will reset your Kubernetes cluster!${NC}"
        read -p "Are you sure? (yes/no): " confirm
        if [ "$confirm" = "yes" ]; then
            run_playbook "reset.yml" "-e confirm_reset=true" "${@:2}"
        else
            echo "Reset cancelled"
        fi
        ;;
        
    help|--help|-h)
        print_usage
        ;;
        
    *)
        echo -e "${RED}Error: Unknown command '$1'${NC}"
        print_usage
        exit 1
        ;;
esac