---
description: This template deploys a Azure Blockchain Service, that currently provides support for the Ethereum Quorum ledger using the IBFT consensus mechanism.
page_type: sample
products:
- azure
- azure-resource-manager
urlFragment: blockchain-asaservice
languages:
- bicep
- json
---
# Blockchain Service

> **Bicep migration:** This sample was converted from ARM JSON to Bicep with
> equivalence checks, but was not deployment-validated as part of the migration.
> Pre-existing issues may remain; this conversion does not confirm that the
> sample deploys successfully.

![Bicep Version](https://azurequickstartsservice.blob.core.windows.net/badges/quickstarts/microsoft.blockchain/blockchain-asaservice/BicepVersion.svg)

![Azure Public Test Date](https://azurequickstartsservice.blob.core.windows.net/badges/quickstarts/microsoft.blockchain/blockchain-asaservice/PublicLastTestDate.svg)
![Azure Public Test Result](https://azurequickstartsservice.blob.core.windows.net/badges/quickstarts/microsoft.blockchain/blockchain-asaservice/PublicDeployment.svg)

![Azure US Gov Last Test Date](https://azurequickstartsservice.blob.core.windows.net/badges/quickstarts/microsoft.blockchain/blockchain-asaservice/FairfaxLastTestDate.svg)
![Azure US Gov Last Test Result](https://azurequickstartsservice.blob.core.windows.net/badges/quickstarts/microsoft.blockchain/blockchain-asaservice/FairfaxDeployment.svg)

![Best Practice Check](https://azurequickstartsservice.blob.core.windows.net/badges/quickstarts/microsoft.blockchain/blockchain-asaservice/BestPracticeResult.svg)
![Cred Scan Check](https://azurequickstartsservice.blob.core.windows.net/badges/quickstarts/microsoft.blockchain/blockchain-asaservice/CredScanResult.svg)

[![Deploy To Azure](https://raw.githubusercontent.com/Azure/azure-quickstart-templates/master/1-CONTRIBUTION-GUIDE/images/deploytoazure.svg?sanitize=true)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2FAzure%2Fazure-quickstart-templates%2Fmaster%2Fquickstarts%2Fmicrosoft.blockchain%2Fblockchain-asaservice%2Fazuredeploy.json)  [![Visualize](https://raw.githubusercontent.com/Azure/azure-quickstart-templates/master/1-CONTRIBUTION-GUIDE/images/visualizebutton.svg?sanitize=true)](http://armviz.io/#/?load=https%3A%2F%2Fraw.githubusercontent.com%2FAzure%2Fazure-quickstart-templates%2Fmaster%2Fquickstarts%2Fmicrosoft.blockchain%2Fblockchain-asaservice%2Fazuredeploy.json)

This template deploys a **Azure Blockchain Service**. Azure Blockchain Service is a fully-managed ledger service in Azure. It enables users to grow and operate blockchain networks at scale with simplified network formation, consortium management, and governance. As default the template uses a **Basic price tier** that provides 1 vCore CPU. The available locations for this deployment are:

"westeurope",
"eastus",
"southeastasia",
"westeurope",
"northeurope",
"westus2",
"japaneast"

If you're new to Azure Blockchain Service, see:

- [Azure Blockchain Service](https://azure.microsoft.com/services/blockchain-service/)
- [Template reference](https://docs.microsoft.com/azure/templates/microsoft.compute/allversions)

If you are new to template deployment, see:

- [Azure Resource Manager documentation](https://docs.microsoft.com/azure/azure-resource-manager/)
- [Quickstart: Create an Azure Blockchain Service member using an ARM template](https://docs.microsoft.com/azure/blockchain/service/create-member-template)

`Tags: Azure4Student, Blockchain, Beginner, Microsoft.Blockchain/blockchainMembers`
