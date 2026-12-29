# Deploy Heym Core on an Ubuntu VM with Docker Compose

![Azure Public Test Date](https://azurequickstartsservice.blob.core.windows.net/badges/application-workloads/heym/heym-docker-vm/PublicLastTestDate.svg)
![Azure Public Test Result](https://azurequickstartsservice.blob.core.windows.net/badges/application-workloads/heym/heym-docker-vm/PublicDeployment.svg)

![Best Practice Check](https://azurequickstartsservice.blob.core.windows.net/badges/application-workloads/heym/heym-docker-vm/BestPracticeResult.svg)
![Cred Scan Check](https://azurequickstartsservice.blob.core.windows.net/badges/application-workloads/heym/heym-docker-vm/CredScanResult.svg)

![Bicep Version](https://azurequickstartsservice.blob.core.windows.net/badges/application-workloads/heym/heym-docker-vm/BicepVersion.svg)

[![Deploy To Azure](https://raw.githubusercontent.com/Azure/azure-quickstart-templates/master/1-CONTRIBUTION-GUIDE/images/deploytoazure.svg?sanitize=true)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2FAzure%2Fazure-quickstart-templates%2Fmaster%2Fapplication-workloads%2Fheym%2Fheym-docker-vm%2Fazuredeploy.json)
[![Visualize](https://raw.githubusercontent.com/Azure/azure-quickstart-templates/master/1-CONTRIBUTION-GUIDE/images/visualizebutton.svg?sanitize=true)](http://armviz.io/#/?load=https%3A%2F%2Fraw.githubusercontent.com%2FAzure%2Fazure-quickstart-templates%2Fmaster%2Fapplication-workloads%2Fheym%2Fheym-docker-vm%2Fazuredeploy.json)

This template deploys [Heym Core](https://heym.run) on a single Ubuntu Server 24.04 LTS virtual machine. Teams use Heym Core to build and run AI agents on their own infrastructure.

## Sample overview and deployed resources

`main.bicep` creates the virtual machine and its network. A bootstrap script installs Docker and starts Heym Core and PostgreSQL with Docker Compose. The deployment succeeds only after both services are ready.

By default, the first installation resolves `latest` to the latest stable Heym release and pins the image by digest. Restarting the VM keeps that version. To select a specific release at deployment time, set `heymVersion`.

### Microsoft.Compute

- A virtual machine with Trusted Launch, SSH key sign-in and a Standard SSD managed disk
- A Custom Script extension that runs `scripts/bootstrap.sh`

### Microsoft.Network

- A virtual network with one subnet
- A network security group with an optional inbound SSH rule
- A static Standard public IPv4 address
- A network interface that connects the virtual machine to the subnet

## Prerequisites

- An Azure subscription with quota for the selected VM size. The default is `Standard_D2as_v6` with a 32 GiB OS disk.
- An SSH key pair and the public IPv4 address of the computer or network you will connect from
- An email address for the first Heym administrator. This address appears in the deployment parameters and outputs.

## Deployment steps

Select **Deploy to Azure** and choose a new resource group. Enter a VM username, your SSH **public** key and the administrator email. Set `allowedSshSourceAddressPrefix` to your public IPv4 address followed by `/32` to allow SSH from that address. Leaving it blank creates no public SSH rule.

To deploy with the Azure CLI, sign in to your intended subscription and run the following in Bash from the directory containing `main.bicep`. Adjust the public key path if needed.

```bash
(
  set -e
  read -r -p "New resource group name " resourceGroup
  read -r -p "Your public IPv4 address without a prefix " operatorIp
  read -r -p "First administrator email " adminEmail
  publicKey="$(cat "$HOME/.ssh/id_ed25519.pub")"
  az group create --name "$resourceGroup" --location germanywestcentral
  az deployment group create \
    --resource-group "$resourceGroup" \
    --template-file main.bicep \
    --parameters \
      adminUsername=azureuser \
      adminSshPublicKey="$publicKey" \
      allowedSshSourceAddressPrefix="${operatorIp}/32" \
      heymAdminEmail="$adminEmail" \
    --query properties.outputs --output json
)
```

## Usage

### Connect

Heym Core listens on the VM's loopback address. To connect, open **Deployments** in the resource group, select the deployment and open **Outputs**. The CLI example also prints these outputs.

1. On your computer, review and run the command in `sshTunnelCommand` to open an SSH session with port forwarding.
2. In that SSH session, check that `createAdministratorCommand` contains the email you supplied. Run the command and enter a password when prompted.
3. Keep the SSH session open, visit [http://localhost:4017](http://localhost:4017) on your computer and sign in. For subsequent visits, only the SSH tunnel is needed.

### Management

The configuration is in `/opt/heym`. Docker volumes keep the database, files and application keys. Heym Core starts again after a reboot.

```bash
sudo docker compose --project-directory /opt/heym ps
sudo docker compose --project-directory /opt/heym logs --tail 100 heym
```

Deleting the VM also deletes its OS disk. Back up the database, `/opt/heym/.env` and the `heym_data` volume, including the generated keys, outside the VM before you upgrade or delete it. See the [deployment documentation](https://heym.run/docs) for backup, upgrade and HTTPS guidance.

## Notes

- Public registration is disabled.
- PostgreSQL publishes no port on the VM.
- The Docker socket is not mounted into Heym Core. Features that need a sandbox runtime, such as custom Python tools, refuse to run until you configure one.
- The host firewall blocks traffic from the Docker bridge to Azure Instance Metadata Service and to TCP ports 80 and 32526 on the Azure host agent address. DNS remains available.
- If the deployment reports a quota or capacity error, choose another x64 size in `vmSize` or another region.
- Heym Core has no license fee. You pay for the Azure resources that you deploy. The software uses the MIT License with the Commons Clause.

`Tags: Microsoft.Compute/virtualMachines, Microsoft.Compute/virtualMachines/extensions, Microsoft.Network/virtualNetworks, Microsoft.Network/networkInterfaces, Microsoft.Network/networkSecurityGroups, Microsoft.Network/publicIPAddresses, CustomScript, Heym, Docker, AI agents, Ubuntu`
