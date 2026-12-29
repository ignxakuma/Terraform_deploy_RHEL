output "id" {
  description = "Resource ID of the deployed Linux VM."
  value       = module.rhel_vm.id
}

output "name" {
  description = "Name of the deployed Linux VM."
  value       = module.rhel_vm.name
}

output "location" {
  description = "Azure region of the deployed Linux VM."
  value       = module.rhel_vm.location
}

output "private_ip_address" {
  description = "Private IP address of the VM."
  value       = module.rhel_vm.private_ip_address
}
