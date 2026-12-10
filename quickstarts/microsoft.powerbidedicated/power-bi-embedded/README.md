---
description: This template creates a Power BI capacity in Azure, which simplifies how ISVs and developers use Power BI capabilities with embedded analytics.
page_type: sample
products:
- azure
- azure-resource-manager
urlFragment: power-bi-embedded
languages:
- bicep
- json
---
# Create a Power BI Embedded capacity

> **Bicep migration:** This sample was converted from ARM JSON to Bicep with
> equivalence checks, but was not deployment-validated as part of the migration.
> Pre-existing issues may remain; this conversion does not confirm that the
> sample deploys successfully.

![Azure Public Test Date](https://azurequickstartsservice.blob.core.windows.net/badges/quickstarts/microsoft.powerbidedicated/power-bi-embedded/PublicLastTestDate.svg)
![Azure Public Test Result](https://azurequickstartsservice.blob.core.windows.net/badges/quickstarts/microsoft.powerbidedicated/power-bi-embedded/PublicDeployment.svg)

![Azure US Gov Last Test Date](https://azurequickstartsservice.blob.core.windows.net/badges/quickstarts/microsoft.powerbidedicated/power-bi-embedded/FairfaxLastTestDate.svg)
![Azure US Gov Last Test Result](https://azurequickstartsservice.blob.core.windows.net/badges/quickstarts/microsoft.powerbidedicated/power-bi-embedded/FairfaxDeployment.svg)

![Best Practice Check](https://azurequickstartsservice.blob.core.windows.net/badges/quickstarts/microsoft.powerbidedicated/power-bi-embedded/BestPracticeResult.svg)
![Cred Scan Check](https://azurequickstartsservice.blob.core.windows.net/badges/quickstarts/microsoft.powerbidedicated/power-bi-embedded/CredScanResult.svg)

![Bicep Version](https://azurequickstartsservice.blob.core.windows.net/badges/quickstarts/microsoft.powerbidedicated/power-bi-embedded/BicepVersion.svg)

[![Deploy To Azure](https://raw.githubusercontent.com/Azure/azure-quickstart-templates/master/1-CONTRIBUTION-GUIDE/images/deploytoazure.svg?sanitize=true)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2FAzure%2Fazure-quickstart-templates%2Fmaster%2Fquickstarts%2Fmicrosoft.powerbidedicated%2Fpower-bi-embedded%2Fazuredeploy.json)
[![Visualize](https://raw.githubusercontent.com/Azure/azure-quickstart-templates/master/1-CONTRIBUTION-GUIDE/images/visualizebutton.svg?sanitize=true)](http://armviz.io/#/?load=https%3A%2F%2Fraw.githubusercontent.com%2FAzure%2Fazure-quickstart-templates%2Fmaster%2Fquickstarts%2Fmicrosoft.powerbidedicated%2Fpower-bi-embedded%2Fazuredeploy.json)

This template creates a Power BI capacity in Azure, which simplifies how ISVs and developers use Power BI capabilities with embedded analytics.

To use this template, your tenant must be provisioned for Power BI, and the account you specify for the **admin** parameter must be a user in the Power BI tenant. To check whether a user is already in the Power BI tenant, follow these steps:

1. Go to https://powerbi.microsoft.com/get-started/ and select Try free.

1. Enter a user account.

The licensing web site will either tell you that you already have a license or it will walk you through the sign-up process.

`Tags: Power BI Embedded, Microsoft.PowerBIDedicated/capacities`
