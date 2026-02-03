#!/bin/bash

function first {
  echo "$@" | head -1
}

function print-command {
  is_first=true
  for arg in "$@"; do
    if $is_first; then
      printf '  %s' "$arg"
      is_first=false
    else
      printf ' \\\n    %s' "$arg"
    fi
  done
  printf '\n'
}

function fatal {
  echo "$@" >&2
  exit 1
}

### Environment variables ###
if [ -z "$LOCAL_IP" ]; then
  fatal "please set LOCAL_IP"
fi

### AMI ###

images=$(
  aws ec2 describe-images \
  --owners amazon \
  --filters "Name=name,Values=al2023-ami-minimal*x86_64*" \
  --query "sort_by(Images, &Name)[].[Description, ImageId]" \
  --output text
)

first_image=$(first "$images")
echo "Image: $first_image"

# get ami id
ami=$(echo "$first_image" | awk '{print $NF}')

### Subnet ###

subnets=$(
  aws ec2 describe-subnets \
  --query 'Subnets[*].[SubnetId,AvailabilityZone]' \
  --output text
)

first_subnet=$(first "$subnets")
echo "Subnet: $first_subnet"

subnet_id=$(echo "$first_subnet" | awk '{print $1}')

### Security group ###
sg_name="ansible-sample-sg"
sg_id=$(
  aws ec2 create-security-group \
  --group-name "$sg_name" \
  --description "Security group for Ansible sample project, with ingress on port 22 for local ip" \
  --query 'GroupId' \
  --output text \
  2>/dev/null
)
if [ $? = 254 ]; then
  # security group already exists
  sg_id=$(
    aws ec2 describe-security-groups \
    --group-names "$sg_name" \
    | jq -r '.SecurityGroups[0].GroupId'
  )
fi
echo "Security group: $sg_name ($sg_id)"

echo "Allowing ingress on port 22 for ip $LOCAL_IP"
aws ec2 authorize-security-group-ingress \
    --group-id "$sg_id" \
    --protocol tcp \
    --port 22 \
    --cidr "$LOCAL_IP/32" \
    >/dev/null 2>&1
e=$?

if [ $e = 254 ]; then
  echo "  Rule already exists. Exit code: 254" >&2
elif [ $e != 0 ]; then
  fatal "Exit code: $e"
fi

### Keypair ###

keypairs=$(
  aws ec2 describe-key-pairs \
  --query 'KeyPairs[*].KeyName' \
  --output text
)

keypair=$(first "$keypairs")

# echo "Use keypair $first_keypair?"
if ! gum confirm "Use keypair $keypair?" ; then
  echo "Please create a new keypair before running this script again." >&2
  echo "  E.g. 'aws ec2 create-key-pair --key-name <name> --query \"KeyMaterial\" --output text > ~/.ssh/my-new-keypair.pem'" >&2
  exit 1
fi

echo "Keypair: $keypair"

###

instance_name="ansible-sample-ec2-instance"

user_data="$(dirname $0)/user-data.sh"

cmd=(
  "aws ec2 run-instances"
  '--image-id "'"$ami"'"'
  "--instance-type t2.micro"
  '--key-name "'"$keypair"'"'
  '--security-group-ids "'"$sg_id"'"'
  '--subnet-id "'"$subnet_id"'"'
  "--tag-specifications 'ResourceType=instance,Tags=[{Key=Name,Value=$instance_name}]'"
  '--user-data "'"file://$user_data"'"'
  "--query 'Instances[0].InstanceId'"
  "--output text"
)

printf "Command:\n\n"
print-command "${cmd[@]}"
printf "\n"

instance_id=$(eval "${cmd[@]}")
echo "Successfully launched instance."
echo "  Name: $instance_name"
echo "  Instance ID: $instance_id"
