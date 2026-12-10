@description('Name of the Azure Relay namespace')
param namespaceName string

@description('Name of the HybridConnection')
param hybridConnectionName string

@description('Location for all resources.')
param location string = resourceGroup().location

resource namespace 'Microsoft.Relay/Namespaces@2018-01-01-preview' = {
  name: namespaceName
  location: location
  sku: {
    name: 'Standard'
  }
  properties: {}
}

resource hybridConnections 'Microsoft.Relay/Namespaces/HybridConnections@2017-04-01' = {
  parent: namespace
  name: hybridConnectionName
  properties: {
    requiresClientAuthorization: 'true'
    userMetadata: 'Meta Data supplied by user for hybridConnections'
  }
}
