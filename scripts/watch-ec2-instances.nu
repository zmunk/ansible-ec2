#!/usr/bin/env nu
clear
print "retrieving data"
loop {
  let instances = (
    aws ec2 describe-instances
    | from json
    | get Reservations.Instances
    | flatten
    | select InstanceId State.Name NetworkInterfaces.Association?.PublicIp?.0?
    | rename InstanceId State PublicIp
  )
  clear
  print $instances
  sleep 5sec
}
