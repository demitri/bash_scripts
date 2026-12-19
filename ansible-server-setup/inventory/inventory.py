#!/usr/bin/env python
#
# Description: Dynamic inventory script for Ansible that generates inventory from environment variables
# Dependencies: Python 3
# Usage: 
#   1. Set environment variables:
#      export SERVER_IP=192.168.1.100
#      export SERVER_USER=ubuntu
#      export SERVER_NAME=my-server (optional, defaults to "new-server")
#   2. Run with Ansible:
#      ansible-playbook -i inventory.py playbooks/server_setup.yml
#
# This script reads server information from environment variables and generates
# a dynamic Ansible inventory in JSON format. SERVER_IP is required.
#

import os
import json
import sys

# Get environment variables or use defaults
server_ip = os.environ.get('SERVER_IP', '')
server_user = os.environ.get('SERVER_USER', 'ubuntu')
server_name = os.environ.get('SERVER_NAME', 'new-server')

# Check if IP is provided
if not server_ip:
    print("ERROR: SERVER_IP environment variable must be set", file=sys.stderr)
    sys.exit(1)

# Create the inventory structure
inventory = {
    '_meta': {
        'hostvars': {
            server_name: {
                'ansible_host': server_ip,
                'ansible_user': server_user,
                'ansible_python_interpreter': '/usr/bin/env python3'
            }
        }
    },
    'servers': {
        'hosts': [server_name]
    },
    'all': {
        'children': ['servers']
    }
}

# Print the inventory in JSON format
print(json.dumps(inventory, indent=2))