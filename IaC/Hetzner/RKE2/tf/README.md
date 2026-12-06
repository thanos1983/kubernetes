# Project Hetzner

## Caution, if this is first deployment and the user has not being created prerequisites yet, the user must first navigate to prerequisites directory and apply the code there first.

### List active subscription(s)

The user should list his active subscription(s) and make sure that the default subscription is the one that we want to
use. Sample:

````bash
$ az account list --output table --all
Name                           CloudName    SubscriptionId                        TenantId                              State    IsDefault
---------------------------- ---------- ----------------------------------- ----------------------------------- ------ -----------
LSAC-Digital-Solutions         AzureCloud   <SubscriptionId>                      <TenantId>                            Enabled  True
````

### Change the active subscription

Because it might not be the default subscription the one that the user wants to use we need to change the subscription.
Sample:

````bash
# change the active subscription using the subscription name
$ az account set --subscription "LSAC-Digital-Solutions"

# change the active subscription using the subscription ID
$ az account set --subscription "xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx"

# verify the default active subscription by using list
$ az account list --query "[?isDefault]"
[
  {
    "cloudName": "AzureCloud",
    "homeTenantId": "<homeTenantId>",
    "id": "<id>",
    "isDefault": true,
    "managedByTenants": [],
    "name": "LSAC-Digital-Solutions",
    "state": "Enabled",
    "tenantId": "<tenantId>",
    "user": {
      "name": "<user>@NNIT.COM",
      "type": "user"
    }
  }
]
````

Now the user can use the associated subscription to query, create, update, destroy resources etc etc.

### Python Virtual Environments

The user should always use venv. By doing so we can install any Python3 version we want and also install any pip
packages without affecting any other project. The following steps show to do so:

[//]: # (Create Virtual Environment)
1. $ python3 -m venv .venv

[//]: # (Activate Virtual Environment)
2. $ source .venv/bin/activate

[//]: # (Prepare pip)
3. $ python3 -m pip install --upgrade pip

[//]: # (Install packages using pip)
4. $ python3 -m pip install --upgrade kubernetes passlib hvac openshift

[//]: # (Execute your code)
5. $ bash deploy.sh

[//]: # (Deactivate virtual environment)
6. $ deactivate

### WSL with terraform

If the user is using WSL(1/2) with terraform, because of the Multi Factor Authenticator (MFA) procedure the following
steps need to be applied. Sample:

````bash
# install python required packages
sudo apt-get install -y python3-kubernetes python3-passlib python3-hvac python3-k8sclient python3-openshift
# install wslu on e.g. Ubuntu WSL
sudo apt install wslu -y
# add these two lines to your shell's RC file, e.g. .bashrc or .zshrc.
export DISPLAY=:0
export BROWSER=/usr/bin/wslview
````

Then the user will be able to log in to Azure via terminal e.g. Sample:

````bash
az login --use-device-code

# or directly to a specific tenant (if desired)
az login --use-device-code --tenant <TenantId>
````

### The following steps will assume that prerequisites have being already met.

#### terraform init

Because we want to use different containers in Storage Account per stage (environment) we need to use different init
version file. Sample of code for dev (replace per stage):

````bash
$ tofu -chdir=IaC/Hetzner/RKE2/tf init -upgrade -reconfigure -backend-config=initVersion/version-test.hcl
````

#### terraform plan

Next step the user should plan the infrastructure to be added / created on the desired Resource Group (RG). Since we
want to use different variables per stage we need to have different tfvars files. Sample of code:

````bash
$ tofu -chdir=IaC/Hetzner/RKE2/tf plan -out=planOutput -var-file=tfvars/test.tfvars
````

#### terraform apply

The user needs to review the previous steps in the screen before applying. It is highly important to understand that
terraform will modify the infrastructure based on the plan. Assuming that the resources are according to the desired
output the user can apply the modifications. Sample of code:

````bash
$ tofu -chdir=IaC/Hetzner/RKE2/tf apply "planOutput"
````

#### terraform destroy

In case that the user wants to **completely destroy all** resources (based on the existing `main.tf` file) it can be
accomplished with the following sample of code:

_First plan (so the user can view what resources will be affected)._

````bash
$ tofu -chdir=IaC/Hetzner/RKE2/tf plan -destroy -out destroyPlan -var-file=tfvars/test.tfvars
````

_Then apply (no return after this step)._

````bash
$ tofu -chdir=IaC/Hetzner/RKE2/tf apply "destroyPlan"
````

In case the user decides to destroy a specific resource it can be accomplished by using the ``-target`` flag. Sample:

````bash
$ tofu -chdir=IaC/Hetzner/RKE2/tf plan -destroy -target module.da_projektet_df -out destroyPlan -var-file=tfvars/test.tfvars
````

#### terraform import

If the user needs to import (already existing resources) please follow the example code below on how to do that:

Sample of error:

````bash
$ tofu -chdir=IaC/Hetzner/RKE2/tf apply "planOutput"
Acquiring state lock. This may take a few moments...
module.hetzner_projekt_resource_group.azurerm_resource_group.resource_group: Creating...
╷
│ Error: A resource with the ID "/subscriptions/<subscription-id>/resourceGroups/devhetznerrg" already exists to be managed via Terraform this resource needs to be imported numbero the State. Please see the resource documentation for "azurerm_resource_group" for more information.
│
│   with module.hetzner_projekt_resource_group.azurerm_resource_group.resource_group,
│   on .terraform/modules/hetzner_projekt_resource_group/tf/modules/ResourceGroup/main.tf line 1, in resource "azurerm_resource_group" "resource_group":
│    1: resource "azurerm_resource_group" "resource_group" {
│
╵
Releasing state lock. This may take a few moments...
````

On this example the error is coming from module (
resource) `module.hetzner_projekt_resource_group.azurerm_resource_group.resource_group`

So the user needs to import the resource(s) at this ponumber. For every resource the user needs to read the official
documentation. On this
example [azurerm_resource_group](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/resource_group).

Sample of process:

````bash
$ tofu -chdir=IaC/Hetzner/RKE2/tf import -var-file=tfvars/test.tfvars module.hetzner_projekt_resource_group.azurerm_resource_group.resource_group "/subscriptions/5dd4eb6a-9fc8-4def-82e8-625f1852e5de/resourceGroups/devhetznerrg"
Acquiring state lock. This may take a few moments...
module.hetzner_projekt_resource_group.azurerm_resource_group.resource_group: Importing from ID "/subscriptions/<subscription-id>/resourceGroups/devhetznerrg"...
module.hetzner_projekt_resource_group.azurerm_resource_group.resource_group: Import prepared!
  Prepared azurerm_resource_group for import
module.hetzner_projekt_resource_group.azurerm_resource_group.resource_group: Refreshing state... [id=/subscriptions/<subscription-id>/resourceGroups/devhetznerrg]

Import successful!

The resources that were imported are shown above. These resources are now in
your Terraform state and will henceforth be managed by Terraform.

Releasing state lock. This may take a few moments...
````

#### terraform fmt

If the user needs to format the code via command line please follow the example code below on how to do that:

Sample of error:

````bash
$ tofu fmt -recursive .
IaC/Hetzner/RKE2/tf/locals.tf
IaC/Hetzner/RKE2/tf/main.tf
IaC/Hetzner/RKE2/tf/provider.tf
````

#### Tofu State List Resources

The tofu state list command is used to list resources within
a [OpenTofu state](https://opentofu.org/docs/cli/commands/state/list/).

Sample of process:

````bash
$ tofu -chdir=IaC/Hetzner/RKE2/tf state list
data.azuread_client_config.current
data.azurerm_client_config.current
data.azurerm_subscription.subscription
data.external.certs
.
.
.
````

Example: Remove all Instances of a Resource

````bash
$ tofu -chdir=IaC/Hetzner/RKE2/tf state rm module.project_k8s_cluster_helm_deployment\[\"promtail\"\].helm_release.release
Removed module.project_k8s_cluster_helm_deployment["promtail"].helm_release.release
Successfully removed 1 resource instance(s).

#### Troubleshooting service that does not start

Sample of code:

````bash
$ sudo journalctl -u <service-name> -n <number of lines from the end> -f
````

#### Ansible Debugging modules

If the user desires to debug a module (Ansible role) for testing purposes the syntax should be the following:

````bash
ansible-playbook -i <remote node IP>, IaC/Hetzner/RKE2/tf/playbook.yml --tags ping
````

The user needs to have the role included in ``IaC/Hetzner/RKE2/tf/playbook.yml`` file before using the tags.

#### Ansible Vault

If the user desires to use encrypted files on the repository we need to encrypt the file. Sample of code:

````bash
$ ansible-vault encrypt IaC/Hetzner/RKE2/tf/vault/vault.yml --vault-pass-file <path-to-password-file>
````

If the user desires to view encrypted files on the repository. Sample of code:

````bash
$ ansible-vault view IaC/Hetzner/RKE2/tf/vault/vault.yml --vault-pass-file <path-to-password-file>
````

If the user desires to edit encrypted files on the repository. Sample of code:

````bash
$ ansible-vault edit IaC/Hetzner/RKE2/tf/vault/vault.yml --vault-pass-file <path-to-password-file>
````

#### Troubleshooting Cloud-Init

If the VM once provisioned is not started then the user can view the logs as to what went wrong. Sample of code:

````bash
$ cloud-init status --wait
status: error
````

As a next step the user can look for the error. Sample of code:

````bash
$ sudo systemctl status cloud-init-local.service cloud-init-network.service cloud-config.service cloud-final.service
Unit cloud-init-network.service could not be found.
● cloud-init-local.service - Cloud-init: Local Stage (pre-network)
     Loaded: loaded (/lib/systemd/system/cloud-init-local.service; enabled; vendor preset: enabled)
     Active: active (exited) since Sun 2026-01-11 17:28:07 UTC; 5min ago
   Main PID: 601 (code=exited, status=0/SUCCESS)
        CPU: 1.041s

Jan 11 17:28:06 linuxhaproxy systemd[1]: Starting Cloud-init: Local Stage (pre-network)...
Jan 11 17:28:07 linuxhaproxy cloud-init[612]: Cloud-init v. 25.2-0ubuntu1~22.04.1 running 'init-local' at Sun, 11 Jan 2026 17:28:07 +0000. Up 8.66 seconds.
Jan 11 17:28:07 linuxhaproxy systemd[1]: Finished Cloud-init: Local Stage (pre-network).

● cloud-config.service - Cloud-init: Config Stage
     Loaded: loaded (/lib/systemd/system/cloud-config.service; enabled; vendor preset: enabled)
     Active: active (exited) since Sun 2026-01-11 17:28:12 UTC; 5min ago
   Main PID: 811 (code=exited, status=0/SUCCESS)
      Tasks: 0 (limit: 4530)
     Memory: 172.0K
        CPU: 791ms
     CGroup: /system.slice/cloud-config.service

Jan 11 17:28:11 linuxhaproxy systemd[1]: Starting Cloud-init: Config Stage...
Jan 11 17:28:12 linuxhaproxy cloud-init[816]: Cloud-init v. 25.2-0ubuntu1~22.04.1 running 'modules:config' at Sun, 11 Jan 2026 17:28:12 +0000. Up 13.62 seconds.
Jan 11 17:28:12 linuxhaproxy systemd[1]: Finished Cloud-init: Config Stage.

× cloud-final.service - Cloud-init: Final Stage
     Loaded: loaded (/lib/systemd/system/cloud-final.service; enabled; vendor preset: enabled)
     Active: failed (Result: exit-code) since Sun 2026-01-11 17:28:27 UTC; 4min 55s ago
    Process: 817 ExecStart=/usr/bin/cloud-init modules --mode=final (code=exited, status=1/FAILURE)
   Main PID: 817 (code=exited, status=1/FAILURE)
        CPU: 12.918s

Jan 11 17:28:27 linuxhaproxy cloud-init[821]: Failed to restart haproxy.service: Unit haproxy.service not found.
Jan 11 17:28:27 linuxhaproxy cloud-init[821]: 2026-01-11 17:28:27,399 - cc_scripts_user.py[WARNING]: Failed to run module scripts-user (scripts in /var/lib/cloud/instance/scripts)
Jan 11 17:28:27 linuxhaproxy cloud-init[821]: 2026-01-11 17:28:27,404 - log_util.py[WARNING]: Running module scripts-user (<module 'cloudinit.config.cc_scripts_user' from '/usr/lib/python3/dist-packages/cloudin>
Jan 11 17:28:27 linuxhaproxy cloud-init[1435]: 3072 SHA256:10UxuNFuQFeqCKu4/Pp7qZoR3IvVQwNtBslqKhjJFao root@linuxhaproxy (RSA)
Jan 11 17:28:27 linuxhaproxy cloud-init[1436]: -----END SSH HOST KEY FINGERPRINTS-----
Jan 11 17:28:27 linuxhaproxy cloud-init[821]: Cloud-init v. 25.2-0ubuntu1~22.04.1 finished at Sun, 11 Jan 2026 17:28:27 +0000. Datasource DataSourceHetzner.  Up 28.94 seconds
Jan 11 17:28:27 linuxhaproxy systemd[1]: cloud-final.service: Main process exited, code=exited, status=1/FAILURE
Jan 11 17:28:27 linuxhaproxy systemd[1]: cloud-final.service: Failed with result 'exit-code'.
Jan 11 17:28:27 linuxhaproxy systemd[1]: Failed to start Cloud-init: Final Stage.
Jan 11 17:28:27 linuxhaproxy systemd[1]: cloud-final.service: Consumed 12.918s CPU time.
````

More information can be found from the official
documentation [Cloud-init did not run](https://cloudinit.readthedocs.io/en/latest/howto/debugging.html#cloud-init-did-not-run).

#### Important Requirements

The requirements are the following:

- TF installed
- docker daemon running
- The user which will be used to create the resources should have enough permissions (sample as owner or custom RBAC
  role) to create / assign README access on the Subscription level and also Resource Group level. More information can
  be found on the Microsoft
  forum [Can't deploy Azure Open AI models due "No quota is available for this deployment. You can request for more quota."](https://learn.microsoft.com/en-us/answers/questions/1339528/cant-deploy-azure-open-ai-models-due-no-quota-is-a)
