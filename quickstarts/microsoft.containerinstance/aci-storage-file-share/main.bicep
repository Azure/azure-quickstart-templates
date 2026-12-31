@description('Storage Account type')
@allowed([
  'Standard_LRS'
  'Standard_GRS'
  'Standard_ZRS'
])
param storageAccountType string = 'Standard_LRS'

@description('Storage Account Name')
param storageAccountName string = uniqueString(resourceGroup().id)

@description('File Share Name')
param fileShareName string

@description('Container Instance Location')
param containerInstanceLocation string = location

@description('Location for all resources.')
param location string = resourceGroup().location

var image = 'mcr.microsoft.com/azure-cli:2.94.1-azurelinux3.0'
var cpuCores = '1.0'
var memoryInGb = '1.5'
var containerGroupName = 'createshare-containerinstance'
var containerName = 'createshare'

resource storageAccount 'Microsoft.Storage/storageAccounts@2019-06-01' = {
  name: storageAccountName
  location: location
  sku: {
    name: storageAccountType
  }
  kind: 'StorageV2'
}

resource containerGroup 'Microsoft.ContainerInstance/containerGroups@2019-12-01' = {
  name: containerGroupName
  location: containerInstanceLocation
  properties: {
    containers: [
      {
        name: containerName
        properties: {
          image: image
          command: [
            'az'
            'storage'
            'share'
            'create'
            '--name'
            fileShareName
          ]
          environmentVariables: [
            {
              name: 'AZURE_STORAGE_KEY'
              secureValue: listKeys(storageAccountName, '2019-06-01').keys[0].value
            }
            {
              name: 'AZURE_STORAGE_ACCOUNT'
              value: storageAccountName
            }
          ]
          resources: {
            requests: {
              cpu: cpuCores
              memoryInGb: memoryInGb
            }
          }
        }
      }
    ]
    restartPolicy: 'OnFailure'
    osType: 'Linux'
  }
  dependsOn: [
    storageAccount
  ]
}
