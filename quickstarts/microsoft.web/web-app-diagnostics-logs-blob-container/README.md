---
description: Deploy a Web App with diagnostics logging to Storage Account Blob Container enabled.
page_type: sample
products:
- azure
- azure-resource-manager
urlFragment: web-app-diagnostics-logs-blob-container
languages:
- bicep
- json
---
# Web App with diagnostics logging to Blob Container

> **Bicep migration:** This sample was converted from ARM JSON to Bicep with
> equivalence checks, but was not deployment-validated as part of the migration.
> Pre-existing issues may remain; this conversion does not confirm that the
> sample deploys successfully.

![Bicep Version](https://azurequickstartsservice.blob.core.windows.net/badges/quickstarts/microsoft.web/web-app-diagnostics-logs-blob-container/BicepVersion.svg)

![Azure Public Test Date](https://azurequickstartsservice.blob.core.windows.net/badges/quickstarts/microsoft.web/web-app-diagnostics-logs-blob-container/PublicLastTestDate.svg)
![Azure Public Test Result](https://azurequickstartsservice.blob.core.windows.net/badges/quickstarts/microsoft.web/web-app-diagnostics-logs-blob-container/PublicDeployment.svg)

![Azure US Gov Last Test Date](https://azurequickstartsservice.blob.core.windows.net/badges/quickstarts/microsoft.web/web-app-diagnostics-logs-blob-container/FairfaxLastTestDate.svg)
![Azure US Gov Last Test Result](https://azurequickstartsservice.blob.core.windows.net/badges/quickstarts/microsoft.web/web-app-diagnostics-logs-blob-container/FairfaxDeployment.svg)

![Best Practice Check](https://azurequickstartsservice.blob.core.windows.net/badges/quickstarts/microsoft.web/web-app-diagnostics-logs-blob-container/BestPracticeResult.svg)
![Cred Scan Check](https://azurequickstartsservice.blob.core.windows.net/badges/quickstarts/microsoft.web/web-app-diagnostics-logs-blob-container/CredScanResult.svg)

[![Deploy To Azure](https://raw.githubusercontent.com/Azure/azure-quickstart-templates/master/1-CONTRIBUTION-GUIDE/images/deploytoazure.svg?sanitize=true)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2FAzure%2Fazure-quickstart-templates%2Fmaster%2Fquickstarts%2Fmicrosoft.web%2Fweb-app-diagnostics-logs-blob-container%2Fazuredeploy.json)
[![Deploy To Azure US Gov](https://raw.githubusercontent.com/Azure/azure-quickstart-templates/master/1-CONTRIBUTION-GUIDE/images/deploytoazuregov.svg?sanitize=true)](https://portal.azure.us/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2FAzure%2Fazure-quickstart-templates%2Fmaster%2Fquickstarts%2Fmicrosoft.web%2Fweb-app-diagnostics-logs-blob-container%2Fazuredeploy.json)
[![Visualize](https://raw.githubusercontent.com/Azure/azure-quickstart-templates/master/1-CONTRIBUTION-GUIDE/images/visualizebutton.svg?sanitize=true)](http://armviz.io/#/?load=https%3A%2F%2Fraw.githubusercontent.com%2FAzure%2Fazure-quickstart-templates%2Fmaster%2Fquickstarts%2Fmicrosoft.web%2Fweb-app-diagnostics-logs-blob-container%2Fazuredeploy.json)

This template deploys a Web App with diagnostics logging to Storage Account Blob Container.

This template uses the `listAccountSas` function to retrieve Storage Account SAS and then connect Storage Account (and its blob container) with Web App ([ARM function reference](https://docs.microsoft.com/azure/azure-resource-manager/resource-group-template-functions-resource#listaccountsas-listkeys-listsecrets-and-list), [API endpoint reference](https://docs.microsoft.com/rest/api/storagerp/storageaccounts/listaccountsas)). By using `listAccountSas` whole solution can be deployed in a single step - there is no need for getting and providing Storage Account SAS explicitly by the user.

`Tags: App Service, Web Application, Storage Account, Diagnostics Logs, Blob Container, Microsoft.Storage/storageAccounts, blobServices/containers, Microsoft.Web/serverfarms, Microsoft.Web/sites, config`

