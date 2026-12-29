module "rhel_vm" {
  source = "../.."

  APP_NAME             = "myapp"
  ENVIRONMENT          = "dev"
  LOCATION             = "eastus"
  admin_ssh_public_key = file("~/.ssh/id_ed25519.pub")
}
