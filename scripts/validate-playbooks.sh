#!/bin/bash

# Simple validation script for Ansible playbooks
# Checks syntax and basic structure

echo "=== Ansible Playbook Validation ==="

# Check if ansible-playbook command exists
if ! command -v ansible-playbook &> /dev/null; then
    echo "ERROR: ansible-playbook command not found"
    exit 1
fi

# Function to check playbook syntax
check_playbook() {
    local playbook=$1
    echo "Checking $playbook..."
    if ansible-playbook --syntax-check "$playbook" &> /dev/null; then
        echo "✓ $playbook - Syntax OK"
        return 0
    else
        echo "✗ $playbook - Syntax ERROR"
        ansible-playbook --syntax-check "$playbook"
        return 1
    fi
}

# Check all playbooks
failed=0
for playbook in playbooks/*.yml; do
    if [[ -f "$playbook" ]]; then
        if ! check_playbook "$playbook"; then
            failed=$((failed + 1))
        fi
    fi
done

echo ""
if [ $failed -eq 0 ]; then
    echo "✓ All playbooks passed syntax validation"
    exit 0
else
    echo "✗ $failed playbook(s) failed validation"
    exit 1
fi