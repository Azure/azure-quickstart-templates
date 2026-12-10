@description('Name of the Azure Relay namespace')
param nameSpace string

@description('Location for all resources.')
param location string = resourceGroup().location

resource namespaces 'Microsoft.Relay/Namespaces@2018-01-01-preview' = {
  name: nameSpace
  location: location
  kind: 'Relay'
  properties: {}
}
