---
description: Add servers to an existing Azure Local cluster using an ARM template.
page_type: sample
products:
- azure
- azure-resource-manager
urlFragment: add-node
languages:
- json
---
# Add servers to an existing Azure Local cluster

This template adds servers to an existing Azure Local cluster. It adds one server to a standard cluster, or two servers to a rack-aware cluster. It supports Active Directory and AD-less clusters. Deploy the template with `deploymentMode` set to `Validate` first. After validation succeeds, deploy it again with `deploymentMode` set to `Deploy`.

[![Deploy To Azure](https://raw.githubusercontent.com/Azure/azure-quickstart-templates/master/1-CONTRIBUTION-GUIDE/images/deploytoazure.svg?sanitize=true)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2FAzure%2Fazure-quickstart-templates%2Fmaster%2Fquickstarts%2Fmicrosoft.azurestackhci%2Fadd-node%2Fazuredeploy.json)
[![Visualize](https://raw.githubusercontent.com/Azure/azure-quickstart-templates/master/1-CONTRIBUTION-GUIDE/images/visualizebutton.svg?sanitize=true)](https://armviz.io/#/?load=https%3A%2F%2Fraw.githubusercontent.com%2FAzure%2Fazure-quickstart-templates%2Fmaster%2Fquickstarts%2Fmicrosoft.azurestackhci%2Fadd-node%2Fazuredeploy.json)

## Resources

- In `Validate` mode, one edge machine per server is created, unless an edge machine is already linked to that Arc machine.
- Role assignments for the Arc machine identities of the new servers:
  - Azure Stack HCI Device Management Role
  - Azure Stack HCI Connected InfraVMs
  - Key Vault Secrets User for Active Directory clusters
  - Key Vault Secrets Officer and Key Vault Certificates Officer for AD-less clusters
  - Storage Blob Data Contributor on the cluster witness container when the cluster uses a managed identity cloud witness
- If `createNewKeyVault` is `true`, the template creates an RBAC-enabled Key Vault, a diagnostic storage account, and Key Vault audit settings.
- A Key Vault secret containing the local administrator credential. The secret is named `<clusterName>-<firstServerName>-LocalAdminCredential`.
- The `AddServer` job on the existing `Microsoft.AzureStackHCI/clusters` resource.

## Prerequisites

- An existing, deployed Azure Local cluster in the target resource group.
- Arc-enable each new server in the same resource group as the cluster and install the mandatory extensions.
- Register these resource providers:
  - Microsoft.HybridCompute
  - Microsoft.GuestConfiguration
  - Microsoft.HybridConnectivity
  - Microsoft.AzureStackHCI
  - Microsoft.KeyVault
  - Microsoft.Storage
- Use a deployment identity that can create these resources, write Key Vault secrets, and assign roles in the resource group.

## Parameters

| Parameter | Description |
| --- | --- |
| `deploymentMode` | `Validate` or `Deploy`. |
| `clusterName` | Name of the existing Azure Local cluster. |
| `isRackAware` | `false` for a standard cluster (one server) or `true` for a rack-aware cluster (two servers). |
| `serversToAdd` | Servers to add. Each entry has `serverName`, `hostIpv4Address`, and `serverResourceId`. Rack-aware clusters also require `localAvailabilityZoneName` for each server. |
| `createNewKeyVault` | `true` to create a new Key Vault, or `false` to reuse the cluster's existing Key Vault in the same resource group. |
| `keyVaultName` | Name of the Key Vault to create or reuse. |
| `localAdminUserName` / `localAdminPassword` | Local administrator credential for the new servers. |

For a rack-aware cluster, use a `serversToAdd` value like this:

```json
"serversToAdd": {
  "value": [
    {
      "serverName": "node5",
      "hostIpv4Address": "100.69.32.68",
      "serverResourceId": "/subscriptions/<subscription-id>/resourceGroups/<resource-group>/providers/Microsoft.HybridCompute/machines/node5",
      "localAvailabilityZoneName": "Zone1"
    },
    {
      "serverName": "node6",
      "hostIpv4Address": "100.69.32.69",
      "serverResourceId": "/subscriptions/<subscription-id>/resourceGroups/<resource-group>/providers/Microsoft.HybridCompute/machines/node6",
      "localAvailabilityZoneName": "Zone2"
    }
  ]
}
```

## Deployment

Provide the local administrator password at deployment time. Don't store it in the parameter file.

```powershell
New-AzResourceGroupDeployment `
  -ResourceGroupName '<resource-group-name>' `
  -TemplateFile '.\azuredeploy.json' `
  -TemplateParameterFile '.\azuredeploy.parameters.json' `
  -localAdminPassword (Read-Host 'Local admin password' -AsSecureString)
```

After the `Validate` deployment succeeds, run the same command with `-deploymentMode Deploy`.

`Tags: Microsoft.AzureStackHCI/clusters, Microsoft.AzureStackHCI/edgeMachines, hci, add node`
