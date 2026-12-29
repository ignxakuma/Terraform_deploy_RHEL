output "vm_id" {
  description = "Resource ID of the deployed Linux VM."
  value       = module.rhel_vm.vm_id
}

output "public_ip_address" {
  description = "Public IP address of the VM."
  value       = module.rhel_vm.public_ip_address
}

output "private_ip_address" {
  description = "Private IP address of the VM."
  value       = module.rhel_vm.private_ip_address
}
