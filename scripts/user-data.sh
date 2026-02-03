#!/bin/bash
echo "$(date)"
echo "initializing ..."

sudo dnf update -y

echo "Installing uv"
curl -LsSf https://astral.sh/uv/install.sh | sh

echo "Installing ansible"
uv tool install ansible-core --with ansible

echo "Ansible version:"
ansible --version

echo "$(date)"
echo "initialization complete"
