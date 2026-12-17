---
description: Deploy a sample Logic App for custom-data-provided resource events in Microsoft Entra Entitlement Management.
page_type: sample
products:
- azure
- azure-resource-manager
urlFragment: identitygovernance-entitlementmanagement-extensibility-cdpr-sample-logicapp
languages:
- json
---
# Entitlement Management custom-data-provided resource Logic App

![Azure Public Test Date](https://azurequickstartsservice.blob.core.windows.net/badges/demos/identitygovernance-entitlementmanagement-extensibility-cdpr-sample-logicapp/PublicLastTestDate.svg)
![Azure Public Test Result](https://azurequickstartsservice.blob.core.windows.net/badges/demos/identitygovernance-entitlementmanagement-extensibility-cdpr-sample-logicapp/PublicDeployment.svg)
![Best Practice Check](https://azurequickstartsservice.blob.core.windows.net/badges/demos/identitygovernance-entitlementmanagement-extensibility-cdpr-sample-logicapp/BestPracticeResult.svg)
![Cred Scan Check](https://azurequickstartsservice.blob.core.windows.net/badges/demos/identitygovernance-entitlementmanagement-extensibility-cdpr-sample-logicapp/CredScanResult.svg)

[![Deploy To Azure](https://raw.githubusercontent.com/Azure/azure-quickstart-templates/master/1-CONTRIBUTION-GUIDE/images/deploytoazure.svg?sanitize=true)](https://portal.azure.com/#create/Microsoft.Template/uri/https%3A%2F%2Fraw.githubusercontent.com%2FAzure%2Fazure-quickstart-templates%2Fmaster%2Fdemos%2Fidentitygovernance-entitlementmanagement-extensibility-cdpr-sample-logicapp%2Fazuredeploy.json)
[![Visualize](https://raw.githubusercontent.com/Azure/azure-quickstart-templates/master/1-CONTRIBUTION-GUIDE/images/visualizebutton.svg?sanitize=true)](https://armviz.io/#/?load=https%3A%2F%2Fraw.githubusercontent.com%2FAzure%2Fazure-quickstart-templates%2Fmaster%2Fdemos%2Fidentitygovernance-entitlementmanagement-extensibility-cdpr-sample-logicapp%2Fazuredeploy.json)

This template deploys the sample Logic App used by the Microsoft Entra Entitlement Management custom-data-provided resource (CDPR) experience. It complements the existing [access package assignment request](../identitygovernance-entitlementmanagement-extensibility-AccessPackageAssignmentRequest-sample-logicapp/README.md) and [access package assignment](../identitygovernance-entitlementmanagement-extensibility-AccessPackageAssignment-sample-logicapp/README.md) custom-extension samples.

## Prerequisites

- An Azure subscription and permission to deploy a Logic App with a system-assigned managed identity into an existing resource group.
- A Microsoft Entra tenant enabled for the CDPR private preview, with an Entitlement Management catalog and a custom-data-provided resource.
- The Microsoft Graph permissions and resource authorization required by the preview for the Logic App's managed identity to resume CDPR assignments. Deployment creates the identity but does not grant these permissions or register the resource or extension.

This sample targets Azure public cloud only. Endpoint and application ID parameters are preserved from the product template; their presence does not imply support for other clouds.

## What is deployed

The template creates one Consumption Logic App with a system-assigned managed identity. Its HTTP request trigger accepts `source`, `catalogId`, `resourceId`, and `data`. Shared access signature authentication is disabled. Proof-of-possession authentication policies validate the tenant issuer, audience, calling application, HTTP method, ARM host, and workflow resource path.

The workflow validates the catalog and resource IDs, then routes `data.@odata.type` to these branches:

| Branch | Sample behavior |
|:---|:---|
| Assignment request | Parses the request, returns HTTP 202, routes `PendingFulfillment` and `PendingRemoval` to Add/Remove placeholders, then posts the assignment result to the supplied Microsoft Graph callback path using managed identity. |
| Upload data | Parses access review identifiers and provides a placeholder for uploading review data. |
| Apply decision | Parses access review identifiers and provides a placeholder for applying decisions. |
| Update access assignment | Parses the callout and routes assignment status to Add/Remove placeholders. |

Mismatched catalog or resource IDs return HTTP 400. Unsupported event types and unsupported assignment-request resource-role statuses terminate the workflow as failed.

**This is a starter workflow, not a provisioning connector.** Replace the Compose placeholder actions with your target-system operations before using it for real access. In the assignment-request branch, successful placeholders result in a `Fulfilled` callback and a synthetic `originId`; they do not grant or revoke access in an external system. Update that callback to return the actual target-system assignment identifier. The other three branches do not implement external operations or completion callbacks.

## Parameters

| Name | Description | Default |
|:---|:---|:---|
| `name` | Name of the Logic App. | Required |
| `location` | Azure deployment location. | Resource group location |
| `catalogId` | Entitlement Management catalog ID to accept in incoming payloads. | Required |
| `customDataProvidedResourceId` | CDPR resource ID to accept in incoming payloads. An explicitly empty string disables only the resource-ID comparison; prefer a specific ID. | Required |
| `armResource` | ARM host used in the proof-of-possession claims. | `management.azure.com` |
| `issuer` | Token issuer prefix; the subscription tenant ID is appended. | `https://sts.windows.net/` |
| `appId` | Calling application ID for the ESI proof-of-possession policy. | `2829028a-b35b-42cc-86e3-517e751a3e2a` |
| `arAppId` | Calling application ID for the Access Reviews proof-of-possession policy. | `d8c767ef-3e9a-48c4-aef9-562696539b39` |
| `elmAppId` | Calling application ID for the Entitlement Management proof-of-possession policy. | `810dcf14-1858-4bf2-8134-4c369fa3235b` |
| `graphEndpoint` | Microsoft Graph base endpoint for assignment callbacks. | `https://graph.microsoft.com/beta` |
| `audience` | Token audience used by the managed identity for callbacks. | `https://graph.microsoft.com` |

The parameters file uses the repository's `GEN-UNIQUE` and `GEN-GUID` test placeholders. For functional testing, supply your actual Logic App name, catalog ID, and CDPR resource ID; generated GUIDs do not create or identify an existing catalog or resource.

## Deploy and test

Use **Deploy to Azure**, or deploy `azuredeploy.json` from this directory using Azure CLI:

```azurecli
az deployment group create --resource-group <resource-group> --name cdpr-sample-validation --template-file azuredeploy.json --parameters name=<logic-app-name> catalogId=<catalog-id> customDataProvidedResourceId=<cdpr-resource-id>
```

Authorize the created managed identity for the preview callback API, configure the CDPR integration to use the workflow, and implement the relevant placeholders. Exercise Add and Remove assignment requests, verify target-system effects and callback results, and check that mismatched catalog/resource payloads are rejected. A successful ARM deployment alone does not validate these runtime behaviors.

To contribute deployment evidence, deploy the exact template revision in your PR, then retrieve the successful deployment result:

```azurecli
az deployment group show --resource-group <resource-group> --name cdpr-sample-validation --query "{deploymentName:name,correlationId:properties.correlationId,provisioningState:properties.provisioningState}"
```

Add the actual deployment name and correlation ID under `testResult.deployments` in `metadata.json`, with `templateFileName` set to `azuredeploy.json`, following the [contribution guide](../../1-CONTRIBUTION-GUIDE/README.md#testresult). Do not use placeholder deployment results. A repository maintainer must run `/validate` after the contribution checks pass.

## Clean up

Delete the sample Logic App when testing is complete, and remove any related integration configuration and managed-identity permissions. Delete the resource group only if it was created exclusively for this sample and contains no resources you need to keep.

`Tags: Microsoft.Logic/workflows, Request, Http, If, Switch, AADPOP, ManagedServiceIdentity, identityGovernance, entitlementManagement`
