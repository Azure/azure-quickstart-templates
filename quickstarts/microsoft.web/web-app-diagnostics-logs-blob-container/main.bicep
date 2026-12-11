@description('The name of Storage Account.')
param storageAccountName string = concat('storage', uniqueString(resourceGroup().id))

@description('The name of Blob Container to store diagnostics logs from Web App.')
param blobContainerName string = concat(webAppName, '-logs')

@description('The name of the App Service Plan.')
param storageAccountSkuName string = 'Standard_LRS'

@description('The name of the Storage Account Type.')
param storageAccountKind string = 'StorageV2'

@description('The name of the App Service Plan.')
param appServicePlanName string = concat('appServicePlan', '-', uniqueString(resourceGroup().id))

@description('The SKU name of the App Serivce Plan.')
param appServicePlanSkuName string = 'F1'

@description('The name of the Web App.')
param webAppName string = concat('webApp', '-', uniqueString(resourceGroup().id))

@description('The degree of severity for diagnostics logs.')
@allowed([
  'Verbose'
  'Information'
  'Warning'
  'Error'
])
param diagnosticsLogsLevel string = 'Verbose'

@description('Number of days for which the diagnostics logs will be retained.')
param diagnosticsLogsRetentionInDays int = 10

@description('Location for all resources.')
param location string = resourceGroup().location

var blobContainerName_var = toLower(blobContainerName)
var listAccountSasRequestContent = {
  signedServices: 'bfqt'
  signedPermission: 'rwdlacup'
  signedStart: '2018-10-01T00:00:00Z'
  signedExpiry: '2218-10-30T00:00:00Z'
  signedResourceTypes: 'sco'
}

resource storageAccount 'Microsoft.Storage/storageAccounts@2021-02-01' = {
  name: storageAccountName
  location: location
  sku: {
    name: storageAccountSkuName
  }
  kind: storageAccountKind
}

resource blobContainer 'Microsoft.Storage/storageAccounts/blobServices/containers@2021-02-01' = {
  name: '${storageAccountName}/default/${blobContainerName_var}'
  properties: {
    publicAccess: 'Blob'
  }
  dependsOn: [
    storageAccount
  ]
}

resource appServicePlan 'Microsoft.Web/serverfarms@2020-12-01' = {
  name: appServicePlanName
  location: location
  sku: {
    Name: appServicePlanSkuName
  }
}

resource webApp 'Microsoft.Web/sites@2020-12-01' = {
  name: webAppName
  location: location
  properties: {
    name: webAppName
    serverFarmId: appServicePlan.id
  }
  dependsOn: [
    storageAccount
  ]
}

resource diagnosticLogs 'Microsoft.Web/sites/config@2020-12-01' = {
  parent: webApp
  name: 'logs'
  properties: {
    applicationLogs: {
      azureBlobStorage: {
        level: diagnosticsLogsLevel
        sasUrl: '${reference(resourceId('Microsoft.Storage/storageAccounts/', storageAccountName)).primaryEndpoints.blob}${blobContainerName_var}?${listAccountSas(storageAccountName,'2018-02-01',listAccountSasRequestContent).accountSasToken}'
        retentionInDays: diagnosticsLogsRetentionInDays
      }
    }
  }
}
