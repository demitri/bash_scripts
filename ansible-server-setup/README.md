# Ubuntu Server Setup Automation

This repository contains Ansible playbooks and scripts to
automate the setup and personalization of new Ubuntu servers.

## Prerequisites

- Ansible 2.9 or higher
- Python 3
- SSH access to target servers
- SSH key authentication configured (recommended)

## Installation

### macOS

```bash
conda install ansible
```

or

```bash
# Install Homebrew if you don't have it
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# Install Ansible with Homebrew
brew install ansible

# Verify installation
ansible --version
```

### Ubuntu/Debian
```bash
sudo apt update
sudo apt install ansible
```

## Repository Structure

```
ansible-server-setup/
├── inventory/
│   ├── hosts.example         # Example inventory file
│   └── inventory.py          # Dynamic inventory script
├── playbooks/
│   └── server_setup.yml      # Main playbook
├── files/
│   └── bashrc_custom         # Bash customization file
├── setup.sh                  # Helper script
└── README.md                 # This file
```

## Usage Options

### Option 1: Using the Setup Script

The simplest method to run the automation:

```bash
./setup.sh 192.168.1.100 ubuntu my-server
```

### Option 2: Using Environment Variables with Dynamic Inventory

```bash
# Set required environment variables
export SERVER_IP=192.168.1.100
export SERVER_USER=ubuntu
export SERVER_NAME=my-server  # Optional

# Run Ansible with the dynamic inventory script
ansible-playbook -i inventory/inventory.py playbooks/server_setup.yml
```

### Option 3: Creating Your Own Inventory File

1. Copy the example inventory file:
   ```bash
   cp inventory/hosts.example inventory/hosts
   ```

2. Edit `inventory/hosts` with your server details:
   ```
   [servers]
   my-server ansible_host=192.168.1.100 ansible_user=ubuntu
   
   [all:vars]
   ansible_python_interpreter=/usr/bin/env python3
   ```

3. Run Ansible with your inventory:
   ```bash
   ansible-playbook -i inventory/hosts playbooks/server_setup.yml
   ```

## Customization

### GitHub Repository Configuration

The playbook is configured to clone and use scripts from:
```
https://github.com/demitri/bash_scripts.git
```

To use a different repository, edit the `github_repo` variable in `playbooks/server_setup.yml`.

### Adding Custom Tasks

To add more personalization steps:
1. Edit `playbooks/server_setup.yml`
2. Add new tasks under the `tasks` section

### Bash Configuration

The `files/bashrc_custom` file contains bash customizations that will be applied to the target server. Edit this file to customize your bash environment.

## Testing Connectivity

Before running the playbook, test connectivity to your server:

```bash
# With a static inventory file
ansible -i inventory/hosts all -m ping

# With the dynamic inventory script
ansible -i inventory/inventory.py all -m ping
```

## Troubleshooting

If you encounter SSH issues:
- Ensure your SSH key is properly set up
- Try adding `--ask-pass` if you use password authentication
- For sudo permission issues, add `--ask-become-pass`