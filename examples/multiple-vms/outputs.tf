output "vm_ids" {
  description = "Map of VM keys to their resource IDs."
  value       = { for k, vm in module.rhel_vms : k => vm.vm_id }
}

output "private_ip_addresses" {
  description = "Map of VM keys to their private IP addresses."
  value       = { for k, vm in module.rhel_vms : k => vm.private_ip_address }
}

output "public_ip_addresses" {
  description = "Map of VM keys to their public IP addresses (null when disabled)."
  value       = { for k, vm in module.rhel_vms : k => vm.public_ip_address }
}
