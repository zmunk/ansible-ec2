#!/bin/bash
temp=$(mktemp).json || exit 1

aws ec2 describe-instances > $temp

temp2=$(mktemp).json || exit 1

nu -c '
let instances = (
  open '$temp'
  | get Reservations.Instances
  | flatten
  | select InstanceId State.Name NetworkInterfaces.Association?.PublicIp?.0? Tags
  | insert Name {|row| $row.Tags | where Key == "Name" | get -o Value.0}
  | reject Tags
  | rename InstanceId State PublicIp
  | where State != "terminated"
)
print $instances

$instances | save '$temp2

selection=$(
  cat $temp2 | jq -r '.[] | "\(.Name) \(.InstanceId)"' \
  | gum choose --header="Choose which instance to terminate:"
)

if [ -z "$selection" ]; then
  echo "Canceled" >&2
  exit 1
fi

instance_id=$(echo "$selection" | awk '{print $2}')
aws ec2 terminate-instances --instance-ids $instance_id >/dev/null
