@description('location for the the resources to deploy.')
param location string = resourceGroup().location

@description('the name of the Managed Identity resource.')
param userAssignedIdentityName string

@description('the name of the Azure Map Account')
param mapsAccountName string

@description('Input string for new GUID associated with assigning built in role types')
param guid string = sys.guid(resourceGroup().id)

var azureMapsDataReader = subscriptionResourceId(
  'Microsoft.Authorization/roleDefinitions',
  '423170ca-a8f6-4b0f-8487-9e4eb8f49bfa'
)

resource userAssignedIdentity 'Microsoft.ManagedIdentity/userAssignedIdentities@2018-11-30' = {
  name: userAssignedIdentityName
  location: location
}

resource mapsAccount 'Microsoft.Maps/accounts@2018-05-01' = {
  name: mapsAccountName
  location: 'global'
  sku: {
    name: 'S0'
  }
}

resource roleAssignments 'Microsoft.Maps/accounts/providers/roleAssignments@2018-09-01-preview' = {
  name: '${mapsAccountName}/Microsoft.Authorization/${guid}'
  properties: {
    roleDefinitionId: azureMapsDataReader
    principalId: userAssignedIdentity.properties.principalId
    principalType: 'ServicePrincipal'
  }
  dependsOn: [
    mapsAccount
  ]
}
