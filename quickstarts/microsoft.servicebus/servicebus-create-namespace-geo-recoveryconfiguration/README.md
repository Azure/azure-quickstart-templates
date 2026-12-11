---
description: This template allows you to configure Service Bus Geo-disaster recovery alias on premium SKU Namespaces.
page_type: sample
products:
- azure
- azure-resource-manager
urlFragment: servicebus-create-namespace-geo-recoveryconfiguration
languages:
- bicep
- json
---
# Create a Service Bus Geo-recovery

> **Bicep migration:** This sample was converted from ARM JSON to Bicep with
> equivalence checks, but was not deployment-validated as part of the migration.
> Pre-existing issues may remain; this conversion does not confirm that the
> sample deploys successfully.

![Bicep Version](https://azurequickstartsservice.blob.core.windows.net/badges/quickstarts/microsoft.servicebus/servicebus-create-namespace-geo-recoveryconfiguration/BicepVersion.svg)

![Azure Public Test Date](https://azurequickstartsservice.blob.core.windows.net/badges/quickstarts/microsoft.servicebus/servicebus-create-namespace-geo-recoveryconfiguration/PublicLastTestDate.svg)
![Azure Public Test Result](https://azurequickstartsservice.blob.core.windows.net/badges/quickstarts/microsoft.servicebus/servicebus-create-namespace-geo-recoveryconfiguration/PublicDeployment.svg)

![Azure US Gov Last Test Date](https://azurequickstartsservice.blob.core.windows.net/badges/quickstarts/microsoft.servicebus/servicebus-create-namespace-geo-recoveryconfiguration/FairfaxLastTestDate.svg)
![Azure US Gov Last Test Result](https://azurequickstartsservice.blob.core.windows.net/badges/quickstarts/microsoft.servicebus/servicebus-create-namespace-geo-recoveryconfiguration/FairfaxDeployment.svg)

![Best Practice Check](https://azurequickstartsservice.blob.core.windows.net/badges/quickstarts/microsoft.servicebus/servicebus-create-namespace-geo-recoveryconfiguration/BestPracticeResult.svg)
![Cred Scan Check](https://azurequickstartsservice.blob.core.windows.net/badges/quickstarts/microsoft.servicebus/servicebus-create-namespace-geo-recoveryconfiguration/CredScanResult.svg)
 This template allows you to configure Service Bus Geo-disaster recovery alias on premium SKU Namespaces. It deploys Primary and Secondary Namespaces in different regions and Geo-recovery configuration (Alias).

[![Deploy To Azure](https://raw.githubusercontent.com/Azure/azure-quickstart-templates/master/1-CONTRIBUTION-GUIDE/images/deploytoazure.svg?sanitize=true)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2FAzure%2Fazure-quickstart-templates%2Fmaster%2Fquickstarts%2Fmicrosoft.servicebus%2Fservicebus-create-namespace-geo-recoveryconfiguration%2Fazuredeploy.json)
[![Deploy To Azure US Gov](https://raw.githubusercontent.com/Azure/azure-quickstart-templates/master/1-CONTRIBUTION-GUIDE/images/deploytoazuregov.svg?sanitize=true)](https://portal.azure.us/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2FAzure%2Fazure-quickstart-templates%2Fmaster%2Fquickstarts%2Fmicrosoft.servicebus%2Fservicebus-create-namespace-geo-recoveryconfiguration%2Fazuredeploy.json)
[![Visualize](https://raw.githubusercontent.com/Azure/azure-quickstart-templates/master/1-CONTRIBUTION-GUIDE/images/visualizebutton.svg?sanitize=true)](http://armviz.io/#/?load=https%3A%2F%2Fraw.githubusercontent.com%2FAzure%2Fazure-quickstart-templates%2Fmaster%2Fquickstarts%2Fmicrosoft.servicebus%2Fservicebus-create-namespace-geo-recoveryconfiguration%2Fazuredeploy.json)

`Tags: Microsoft.ServiceBus/Namespaces, disasterRecoveryConfigs`
