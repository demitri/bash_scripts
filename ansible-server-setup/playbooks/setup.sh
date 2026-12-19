#!/bin/bash
#
# Description: Helper script to run Ansible playbooks with dynamic server information
# Dependencies: Ansible, Bash
# Usage: ./setup.sh SERVER_IP SERVER_USER [SERVER_NAME]
#   Example: ./setup.sh 192.168.1.100 ubuntu my-server
#
# This script creates a temporary inventory file with the provided server details
# and runs the Ansible playbook against it. The temporary file is deleted after execution.
#

# Get server details
if [ -z "$1" ] || [ -z "$2" ]; then
  echo "Usage: ./setup.sh SERVER_IP SERVER_USER [SERVER_NAME]"
  exit 1
fi

SERVER_IP=$1
SERVER_USER=$2
SERVER_NAME=${3:-"new-server"}

# Create temporary inventory file
cat > temp_inventory << EOF
[servers]
$SERVER_NAME ansible_host=$SERVER_IP ansible_user=$SERVER_USER

[all:vars]
ansible_python_interpreter=/usr/bin/env python3
EOF

# Run ansible with the temporary inventory
ansible-playbook -i temp_inventory playbooks/server_setup.yml

# Clean up
rm temp_inventory