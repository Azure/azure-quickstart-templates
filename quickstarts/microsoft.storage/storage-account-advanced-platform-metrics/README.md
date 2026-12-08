---
description: Deploy a StorageV2 account with geo-redundancy by default, default-deny network access with a trusted-service bypass, and advanced platform metrics for all blob containers.
page_type: sample
products:
- azure
- azure-resource-manager
urlFragment: storage-account-advanced-platform-metrics
languages:
- bicep
- json
---
# Storage account with advanced platform metrics

![Azure Public Test Date](https://azurequickstartsservice.blob.core.windows.net/badges/quickstarts/microsoft.storage/storage-account-advanced-platform-metrics/PublicLastTestDate.svg)
![Azure Public Test Result](https://azurequickstartsservice.blob.core.windows.net/badges/quickstarts/microsoft.storage/storage-account-advanced-platform-metrics/PublicDeployment.svg)

![Azure US Gov Last Test Date](https://azurequickstartsservice.blob.core.windows.net/badges/quickstarts/microsoft.storage/storage-account-advanced-platform-metrics/FairfaxLastTestDate.svg)
![Azure US Gov Last Test Result](https://azurequickstartsservice.blob.core.windows.net/badges/quickstarts/microsoft.storage/storage-account-advanced-platform-metrics/FairfaxDeployment.svg)

![Best Practice Check](https://azurequickstartsservice.blob.core.windows.net/badges/quickstarts/microsoft.storage/storage-account-advanced-platform-metrics/BestPracticeResult.svg)
![Cred Scan Check](https://azurequickstartsservice.blob.core.windows.net/badges/quickstarts/microsoft.storage/storage-account-advanced-platform-metrics/CredScanResult.svg)
![Bicep Version](https://azurequickstartsservice.blob.core.windows.net/badges/quickstarts/microsoft.storage/storage-account-advanced-platform-metrics/BicepVersion.svg)

[![Deploy To Azure](https://raw.githubusercontent.com/Azure/azure-quickstart-templates/master/1-CONTRIBUTION-GUIDE/images/deploytoazure.svg?sanitize=true)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2FAzure%2Fazure-quickstart-templates%2Fmaster%2Fquickstarts%2Fmicrosoft.storage%2Fstorage-account-advanced-platform-metrics%2Fazuredeploy.json)
[![Deploy To Azure US Gov](https://raw.githubusercontent.com/Azure/azure-quickstart-templates/master/1-CONTRIBUTION-GUIDE/images/deploytoazuregov.svg?sanitize=true)](https://portal.azure.us/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2FAzure%2Fazure-quickstart-templates%2Fmaster%2Fquickstarts%2Fmicrosoft.storage%2Fstorage-account-advanced-platform-metrics%2Fazuredeploy.json)
[![Visualize](https://raw.githubusercontent.com/Azure/azure-quickstart-templates/master/1-CONTRIBUTION-GUIDE/images/visualizebutton.svg?sanitize=true)](http://armviz.io/#/?load=https%3A%2F%2Fraw.githubusercontent.com%2FAzure%2Fazure-quickstart-templates%2Fmaster%2Fquickstarts%2Fmicrosoft.storage%2Fstorage-account-advanced-platform-metrics%2Fazuredeploy.json)

This template deploys a **standard StorageV2 account** with **advanced platform metrics** enabled for all blob containers. It configures the `ContainerLevelCapacityMetrics` rule with `AllContainersFilter`, so individual container names do not need to be supplied.

## Sample overview and deployed resources

- **Microsoft.Storage/storageAccounts**: A general-purpose v2 storage account with geo-redundancy by default, the Hot access tier, HTTPS-only access, a minimum TLS version of 1.2, anonymous blob access disabled, and default-deny network access with a trusted-service bypass.
- **Microsoft.Storage/storageAccounts/advancedPlatformMetrics**: The `ContainerLevelCapacityMetrics` child resource, enabled with an all-container filter.

The template does not create containers or upload data. The all-container rule also applies to containers created after deployment. An empty `filterValues` array represents the all-container selection, as specified in the [resource reference](https://learn.microsoft.com/azure/templates/microsoft.storage/2026-09-01/storageaccounts/advancedplatformmetrics).

## Prerequisites

- An Azure subscription and permission to deploy storage accounts and their advanced platform metrics child resources into an existing resource group.
- A region and standard storage SKU that support advanced platform metrics with API version `2026-09-01`.
- Azure CLI for command-line deployment. Bicep is required only when deploying or rebuilding the Bicep source.

This sample targets Azure public cloud (`AzureCloud`). The Azure Government button follows the repository README convention; confirm feature and API availability in that cloud before using it.

## Deployment steps

Use the **Deploy to Azure** button above after the sample has been merged, or deploy the Bicep source with Azure CLI. From this sample's directory, run:

```azurecli
az group create --name rg-storage-advanced-metrics --location westeurope
az deployment group create --resource-group rg-storage-advanced-metrics --name storage-advanced-metrics --template-file main.bicep --parameters @azuredeploy.parameters.json storageAccountName=<globally-unique-name>
```

Replace `<globally-unique-name>` with an available storage account name containing 3-24 lowercase letters and numbers. The template defaults to the resource group's location and `Standard_GRS`. The `storageAccountName` parameter has the example default `stapmexample`; override it because it is not guaranteed to be globally available. Optional parameters are `location` and `storageAccountSku`.

### Storage account naming

The literal example default `stapmexample` meets the naming format, but the template does not generate a globally unique name. Supply an available name when deploying through the portal or CLI. The parameter's `minLength` and `maxLength` constraints enforce the 3-24 character range. Azure Storage validates the allowed characters and global name availability during deployment. Invalid or unavailable names cause deployment to fail; the template passes custom names unchanged rather than silently converting or removing characters. See [Resolve errors for storage account names](https://learn.microsoft.com/azure/azure-resource-manager/troubleshooting/error-storage-account-name).

### Redundancy and template formats

The SKU choices are limited to geo-redundant standard StorageV2 options: `Standard_GRS` (default), `Standard_RAGRS`, `Standard_GZRS`, and `Standard_RAGZRS`. All allowed SKUs replicate data to a secondary region. Locally redundant, zone-redundant-only, and premium account scenarios are outside this sample's scope. Geo-redundant storage generally costs more than locally redundant storage; confirm the secondary region meets your data residency requirements.

Both [main.bicep](main.bicep) and its generated ARM template, [azuredeploy.json](azuredeploy.json), are included. To deploy the JSON template instead, replace `--template-file main.bicep` with `--template-file azuredeploy.json` in the command above.

After changing the Bicep source, regenerate the JSON template to keep both formats synchronized:

```azurecli
az bicep build --file main.bicep --outfile azuredeploy.json
```

## Usage

The deployment returns `deployedStorageAccountName`, `storageAccountId`, and `storageAccountBlobEndpoint`. The blob endpoint is read from the deployed account rather than constructed with a cloud-specific DNS suffix.

### Network access

The storage firewall denies data-plane access by default (`networkAcls.defaultAction: Deny`) while allowing the trusted Microsoft services exception (`networkAcls.bypass: AzureServices`). Trusted services still require appropriate authorization; this exception does not grant anonymous access or allow all Azure-hosted applications through the firewall.

No client IP rules, virtual network rules, or private endpoints are created. Before creating containers, uploading blobs, or listing data from a client, configure an appropriate [network access rule or private endpoint](https://learn.microsoft.com/azure/storage/common/storage-network-security) and grant the necessary data permissions. Requests from clients without an allowed network path are denied, typically with HTTP 403, even when their credentials are valid.

ARM management-plane operations, including deployment and reading the metrics rule below, are separate from blob data-plane access and are not restricted by this storage firewall. Configuring the advanced platform metrics child resource does not require opening a blob data-plane network path.

### Verify the metrics rule

To confirm the metrics configuration, retrieve the deployed account ID and read the child resource:

```powershell
$storageAccountId = az deployment group show --resource-group rg-storage-advanced-metrics --name storage-advanced-metrics --query properties.outputs.storageAccountId.value --output tsv
az rest --method get --url "https://management.azure.com${storageAccountId}/advancedPlatformMetrics/ContainerLevelCapacityMetrics?api-version=2026-09-01" --query properties
```

The response should contain `enabled: true`, `ruleConfig.filterType: AllContainersFilter`, and an empty `ruleConfig.filterValues` array. This confirms rule configuration, not metric emission. Enabling the rule does not imply that metric data is immediately available; after configuring client network access and data permissions, create containers and upload data separately to evaluate container-level capacity metrics.

## Notes

- Storage and monitoring charges may apply. Review [Azure Storage pricing](https://azure.microsoft.com/pricing/details/storage/blobs/) and [Azure Monitor pricing](https://azure.microsoft.com/pricing/details/monitor/) before deploying.
- Delete the test resource group when finished if it contains only resources created for this sample:

  ```azurecli
  az group delete --name rg-storage-advanced-metrics
  ```

`Tags: Microsoft.Storage/storageAccounts, Microsoft.Storage/storageAccounts/advancedPlatformMetrics, StorageV2, blob, monitoring, advanced platform metrics, container capacity, bicep`
