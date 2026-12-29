output "virtual_machines" {
  description = "Map of VM keys to id, name, location, and private IP address."
  value = {
    for k, vm in module.rhel_vms : k => {
      id                 = vm.id
      name               = vm.name
      location           = vm.location
      private_ip_address = vm.private_ip_address
    }
  }
}
