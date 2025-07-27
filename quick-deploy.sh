#!/bin/bash
# Quick Production Deployment Script
# Streamlined setup for production-ready Kubernetes cluster

set -e

# Configuration
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INVENTORY_FILE="${SCRIPT_DIR}/inventory/hosts.yml"
PLAYBOOK_FILE="${SCRIPT_DIR}/playbooks/deploy_production.yml"
CONFIG_FILE="${SCRIPT_DIR}/quick-deploy-config.yml"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Help function
show_help() {
    cat << EOF
Quick Production Deployment Script for Kubernetes

Usage: $0 [OPTIONS]

OPTIONS:
    -h, --help              Show this help message
    -i, --inventory FILE    Ansible inventory file (default: inventory/hosts.yml)
    -c, --config FILE       Configuration file with deployment variables
    -d, --domains DOMAINS   Comma-separated list of domains for wildcard certificates
    -e, --email EMAIL       Email for Let's Encrypt certificates
    -t, --tags TAGS         Ansible tags to run (comma-separated)
    --skip-tags TAGS        Ansible tags to skip (comma-separated)
    --staging               Use Let's Encrypt staging environment (for testing)
    --port-forwarding       Enable port forwarding fallback
    --check                 Run in check mode (dry run)
    --verbose               Enable verbose output
    --limit HOSTS           Limit execution to specific hosts

EXAMPLES:
    # Basic deployment with domain configuration
    $0 -d "example.com,api.example.com" -e "admin@example.com"
    
    # Deployment with staging certificates
    $0 -d "test.com" -e "admin@test.com" --staging
    
    # Deploy only ingress system
    $0 --tags "ingress"
    
    # Check mode (dry run)
    $0 --check -d "example.com" -e "admin@example.com"

CONFIGURATION:
    Create a configuration file (quick-deploy-config.yml) with your settings:
    
    wildcard_domains:
      - domain: "example.com"
        email: "admin@example.com"
        namespaces: ["default", "production"]
      - domain: "api.example.com"  
        email: "admin@example.com"
        namespaces: ["default"]
    
    enable_metallb: true
    enable_port_forwarding_fallback: false
    use_staging_for_testing: false

EOF
}

# Parse command line arguments
DOMAINS=""
EMAIL=""
STAGING=false
PORT_FORWARDING=false
CHECK_MODE=false
VERBOSE=false
TAGS=""
SKIP_TAGS=""
LIMIT=""

while [[ $# -gt 0 ]]; do
    case $1 in
        -h|--help)
            show_help
            exit 0
            ;;
        -i|--inventory)
            INVENTORY_FILE="$2"
            shift 2
            ;;
        -c|--config)
            CONFIG_FILE="$2"
            shift 2
            ;;
        -d|--domains)
            DOMAINS="$2"
            shift 2
            ;;
        -e|--email)
            EMAIL="$2"
            shift 2
            ;;
        -t|--tags)
            TAGS="$2"
            shift 2
            ;;
        --skip-tags)
            SKIP_TAGS="$2"
            shift 2
            ;;
        --staging)
            STAGING=true
            shift
            ;;
        --port-forwarding)
            PORT_FORWARDING=true
            shift
            ;;
        --check)
            CHECK_MODE=true
            shift
            ;;
        --verbose)
            VERBOSE=true
            shift
            ;;
        --limit)
            LIMIT="$2"
            shift 2
            ;;
        *)
            log_error "Unknown option: $1"
            show_help
            exit 1
            ;;
    esac
done

# Validation
log_info "Starting Quick Production Deployment"

if [ ! -f "$INVENTORY_FILE" ]; then
    log_error "Inventory file not found: $INVENTORY_FILE"
    exit 1
fi

if [ ! -f "$PLAYBOOK_FILE" ]; then
    log_error "Playbook file not found: $PLAYBOOK_FILE"
    exit 1
fi

# Create configuration file if domains are provided via command line
if [ -n "$DOMAINS" ] && [ -n "$EMAIL" ]; then
    log_info "Creating configuration from command line parameters"
    
    cat > "$CONFIG_FILE" << EOF
# Quick Deploy Configuration
# Generated on $(date -Iseconds)

wildcard_domains:
EOF
    
    IFS=',' read -ra DOMAIN_ARRAY <<< "$DOMAINS"
    for domain in "${DOMAIN_ARRAY[@]}"; do
        domain=$(echo "$domain" | xargs)  # Trim whitespace
        cat >> "$CONFIG_FILE" << EOF
  - domain: "$domain"
    email: "$EMAIL"
    namespaces: ["default"]
EOF
    done
    
    cat >> "$CONFIG_FILE" << EOF

# Deployment settings
enable_metallb: true
enable_port_forwarding_fallback: $PORT_FORWARDING
use_staging_for_testing: $STAGING

# Advanced settings - configured for public IP access
use_public_ips: true  # Enable public IP detection for external access
gather_from_all_nodes: true  # Gather public IPs from all cluster nodes
nginx_ingress_service_type: "LoadBalancer"
enable_nodeport_fallback: true
metallb_ip_pool: "public-ips"
EOF
    
    log_success "Configuration file created: $CONFIG_FILE"
fi

# Check if configuration file exists
if [ ! -f "$CONFIG_FILE" ]; then
    log_warning "No configuration file found: $CONFIG_FILE"
    log_info "Either provide -c CONFIG_FILE or use -d and -e options"
    show_help
    exit 1
fi

# Validate configuration
log_info "Validating configuration..."

if ! grep -q "wildcard_domains:" "$CONFIG_FILE"; then
    log_error "Configuration file must contain 'wildcard_domains' section"
    exit 1
fi

log_success "Configuration validation passed"

# Build ansible command
ANSIBLE_CMD="ansible-playbook"
ANSIBLE_ARGS="-i $INVENTORY_FILE"

if [ -f "$CONFIG_FILE" ]; then
    ANSIBLE_ARGS="$ANSIBLE_ARGS -e @$CONFIG_FILE"
fi

if [ "$CHECK_MODE" = true ]; then
    ANSIBLE_ARGS="$ANSIBLE_ARGS --check"
    log_info "Running in check mode (dry run)"
fi

if [ "$VERBOSE" = true ]; then
    ANSIBLE_ARGS="$ANSIBLE_ARGS -v"
fi

if [ -n "$TAGS" ]; then
    ANSIBLE_ARGS="$ANSIBLE_ARGS --tags $TAGS"
    log_info "Running with tags: $TAGS"
fi

if [ -n "$SKIP_TAGS" ]; then
    ANSIBLE_ARGS="$ANSIBLE_ARGS --skip-tags $SKIP_TAGS"
    log_info "Skipping tags: $SKIP_TAGS"
fi

if [ -n "$LIMIT" ]; then
    ANSIBLE_ARGS="$ANSIBLE_ARGS --limit $LIMIT"
    log_info "Limited to hosts: $LIMIT"
fi

# Show deployment summary
log_info "Deployment Summary:"
echo "  📁 Inventory: $INVENTORY_FILE"
echo "  📜 Playbook: $PLAYBOOK_FILE" 
echo "  ⚙️  Config: $CONFIG_FILE"
if [ -n "$DOMAINS" ]; then
    echo "  🌐 Domains: $DOMAINS"
fi
if [ -n "$EMAIL" ]; then
    echo "  📧 Email: $EMAIL"
fi
echo "  🧪 Staging: $([ "$STAGING" = true ] && echo "Yes" || echo "No")"
echo "  🔀 Port Forwarding: $([ "$PORT_FORWARDING" = true ] && echo "Yes" || echo "No")"

# Confirm execution (unless in check mode)
if [ "$CHECK_MODE" = false ]; then
    echo ""
    read -p "Proceed with deployment? [y/N]: " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        log_info "Deployment cancelled"
        exit 0
    fi
fi

# Check for required environment variables
log_info "Checking environment..."

if [ -z "$TAILSCALE_AUTHKEY" ]; then
    log_warning "TAILSCALE_AUTHKEY not set - Tailscale configuration may fail"
fi

# Execute deployment
log_info "Starting Ansible deployment..."
echo "Command: $ANSIBLE_CMD $ANSIBLE_ARGS $PLAYBOOK_FILE"
echo ""

START_TIME=$(date +%s)

if $ANSIBLE_CMD $ANSIBLE_ARGS "$PLAYBOOK_FILE"; then
    END_TIME=$(date +%s)
    DURATION=$((END_TIME - START_TIME))
    
    log_success "Deployment completed successfully!"
    log_info "Total duration: ${DURATION} seconds"
    
    if [ "$CHECK_MODE" = false ]; then
        echo ""
        log_info "Next Steps:"
        echo "  1. Check the deployment report: ~/production-deployment-report.txt"
        echo "  2. Configure DNS records as shown in the report"
        echo "  3. Test certificate issuance: kubectl get certificates --all-namespaces"
        echo "  4. Deploy your applications using templates in ~/k8s-wildcard-certs/"
        echo ""
        echo "  📋 Management scripts and configs available in your home directory"
        echo "  🔧 Ingress templates: ~/k8s-wildcard-certs/"
        echo "  📊 Troubleshooting: Check service logs and validation reports"
    fi
else
    END_TIME=$(date +%s)
    DURATION=$((END_TIME - START_TIME))
    
    log_error "Deployment failed after ${DURATION} seconds"
    log_info "Check the Ansible output above for error details"
    log_info "Common issues:"
    echo "  - Network connectivity to target hosts"
    echo "  - SSH key authentication"
    echo "  - Sudo permissions"
    echo "  - Missing environment variables (TAILSCALE_AUTHKEY)"
    
    exit 1
fi