metadata description = 'Deploy a geo-redundant StorageV2 account by default with default-deny network access, trusted-service bypass, and advanced platform metrics enabled for all blob containers.'

@description('Storage account name containing 3-24 lowercase letters and numbers. Replace the example default with a globally unique name. Invalid characters cause deployment to fail.')
@minLength(3)
@maxLength(24)
param storageAccountName string = 'stapmexample'

@description('Azure region for the storage account. Advanced platform metrics and the selected SKU must be available in this region.')
param location string = resourceGroup().location

@description('Geo-redundant storage SKU for a standard StorageV2 account. Defaults to Standard_GRS. Availability depends on the selected region.')
@allowed([
  'Standard_GRS'
  'Standard_RAGRS'
  'Standard_GZRS'
  'Standard_RAGZRS'
])
param storageAccountSku string = 'Standard_GRS'

resource storageAccount 'Microsoft.Storage/storageAccounts@2026-09-01' = {
  name: storageAccountName
  location: location
  sku: {
    name: storageAccountSku
  }
  kind: 'StorageV2'
  properties: {
    accessTier: 'Hot'
    supportsHttpsTrafficOnly: true
    minimumTlsVersion: 'TLS1_2'
    allowBlobPublicAccess: false
    networkAcls: {
      defaultAction: 'Deny'
      bypass: 'AzureServices'
    }
  }
}

resource advancedPlatformMetrics 'Microsoft.Storage/storageAccounts/advancedPlatformMetrics@2026-09-01' = {
  parent: storageAccount
  name: 'ContainerLevelCapacityMetrics'
  properties: {
    enabled: true
    ruleConfig: {
      filterType: 'AllContainersFilter'
      filterValues: []
    }
  }
}

output deployedStorageAccountName string = storageAccount.name
output storageAccountId string = storageAccount.id
output storageAccountBlobEndpoint string = storageAccount.properties.primaryEndpoints.blob
