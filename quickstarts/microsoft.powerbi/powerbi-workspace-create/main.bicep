@description('A unique name for the PowerBI workspace collection. It should match with the following regular expression: ^(?:[a-zA-Z0-9]+-?)+$ or it will raise an error. ')
@minLength(3)
@maxLength(63)
param powerbiWorkspaceName string

@description('provide the sku for powerbi workspace collection.')
@allowed([
  'S1'
  's1'
])
param sku string

@description('Location for all resources.')
param location string = resourceGroup().location

resource powerbiWorkspace 'Microsoft.PowerBI/workspaceCollections@2016-01-29' = {
  name: powerbiWorkspaceName
  location: location
  sku: {
    name: sku
  }
  tags: {
    ObjectName: powerbiWorkspaceName
  }
}

output powerbiWorkspaceName string = powerbiWorkspaceName
