container_name       = "<replace with your Azure container name>"
key                  = "terraform.tfstate"
resource_group_name  = "<replace the Azure resource group name that the Storage Acount exists>"
storage_account_name = "<replace with the Azure Storage Account name for the state file>"
subscription_id      = var.ARM_SUBSCRIPTION_ID_STATE_FILE
