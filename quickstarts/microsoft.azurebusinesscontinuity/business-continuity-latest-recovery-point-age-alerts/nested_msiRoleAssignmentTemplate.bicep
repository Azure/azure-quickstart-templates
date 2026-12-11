targetScope = 'subscription'
param roleDefinitionId string
param MSIName string
param resourceGroupName string

var roleDefinitionArmId = '/subscriptions/${subscription().subscriptionId}/providers/Microsoft.Authorization/roleDefinitions/${roleDefinitionId}'
var msiArmId = '/subscriptions/${subscription().subscriptionId}/resourceGroups/${resourceGroupName}/providers/Microsoft.ManagedIdentity/userAssignedIdentities/${MSIName}'

resource subscriptionId_MSIName_resourceGroupName_roleDefinitionId 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(subscription().subscriptionId, MSIName, resourceGroupName, roleDefinitionId)
  properties: {
    principalId: reference(msiArmId, '2023-01-31', 'Full').properties.principalId
    roleDefinitionId: roleDefinitionArmId
    scope: subscription().id
    ObjectType: 'ServicePrincipal'
  }
}
