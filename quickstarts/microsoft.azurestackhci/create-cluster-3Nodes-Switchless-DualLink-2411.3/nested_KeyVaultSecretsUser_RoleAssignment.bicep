param arcNodeResourceIds1 array

resource KVSU_RoleAssign_arcNodeResourceIds1 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
  for item in arcNodeResourceIds1: {
    name: guid('KVSU-RoleAssign${item}')
    properties: {
      mode: 'Incremental'
      roleDefinitionId: '${subscription().id}/providers/Microsoft.Authorization/roleDefinitions/4633458b-17de-408a-b874-0445c86b69e6'
      principalId: reference(item, '2023-10-03-preview', 'full').identity.principalId
      scope: resourceGroup().id
      description: '${substring(item,lastIndexOf(item,'/'))}- Key Vault Secrets User'
    }
  }
]
