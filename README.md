# Setup

## Launch EC2 instance

NOTE: it is crucial that the AMI is an Amazon Linux 2023 instance.

    LOCAL_IP=$(myip) ./scripts/launch-ec2.sh

## Create hosts.ini
```dosini
[all:vars]
ansible_ssh_private_key_file = <path-to-keypair>

[webservers]
<instance-ip> ansible_user=ec2-user
```

## Run playbook

    ansible-playbook -i hosts.ini playbook.yml | tee output.log

----------------------------------------------------------------------------------------------------

# View userdata logs

    ssh -i ~/.ssh/keypair2025.pem ec2-user@<instance-ip> "sudo cat /var/log/cloud-init-output.log"

# View EC2 instances

    ./scripts/watch-ec2-instances.nu

# Connect to EC2 instance

    ssh -i ~/.ssh/keypair2025.pem ec2-user@<instance-ip>


# Terminate instance

    ./scripts/terminate-ec2.sh
