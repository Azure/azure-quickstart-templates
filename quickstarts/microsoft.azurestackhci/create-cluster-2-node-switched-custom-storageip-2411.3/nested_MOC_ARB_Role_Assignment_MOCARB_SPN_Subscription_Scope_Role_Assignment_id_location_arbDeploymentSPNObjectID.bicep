targetScope = 'subscription'

param arbDeploymentSPNObjectID1 string

resource ARB_arbDeploymentSPNObjectID1 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid('ARB-${arbDeploymentSPNObjectID1}')
  properties: {
    mode: 'Incremental'
    roleDefinitionId: '${subscription().id}/providers/Microsoft.Authorization/roleDefinitions/7b1f81f9-4196-4058-8aae-762e593270df'
    principalId: arbDeploymentSPNObjectID1
  }
}
