# ------------------------------------------------------------------------------
# State Moves
# ------------------------------------------------------------------------------
# Add static `moved` blocks here whenever fixed resource or module addresses
# are renamed or refactored.
#
# Note: Moving from count/single-instance resources (e.g.
# azurerm_linux_virtual_machine.this) to dynamic for_each map keys
# ("${environment}-${name}") cannot be expressed in a static `moved` block
# because Terraform requires literal keys in `moved.to`. Consumers migrating
# existing state should run `terraform state mv` with their resolved
# "${environment}-${name}" key.
#
# Example:
# moved {
#   from = azurerm_linux_virtual_machine.old_name
#   to   = azurerm_linux_virtual_machine.this["dev-myapp-dev-vm"]
# }
