@description('Name of the Azure Compute Gallery.')
param galleryName string

@description('Name of the Image Definition.')
param galleryImageDefinitionName string

@description('Location of the Azure Compute Gallery.')
param location string = resourceGroup().location

resource galleryImageDefinition 'Microsoft.Compute/galleries/images@2019-12-01' = {
  name: concat(galleryName, '/', galleryImageDefinitionName)
  location: location
  properties: {
    description: 'Sample Gallery Image Description'
    osType: 'Linux'
    osState: 'Generalized'
    endOfLifeDate: '2030-01-01'
    identifier: {
      publisher: 'myPublisher'
      offer: 'myOffer'
      sku: 'mySku'
    }
    recommended: {
      vCPUs: {
        min: '1'
        max: '64'
      }
      memory: {
        min: '2048'
        max: '307720'
      }
    }
  }
}
