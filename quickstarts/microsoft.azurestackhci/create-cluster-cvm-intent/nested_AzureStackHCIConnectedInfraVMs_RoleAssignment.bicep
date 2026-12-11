param arcNodeResourceIds1 array

resource INFRAVM_RoleAssign_arcNodeResourceIds1 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
  for item in arcNodeResourceIds1: {
    name: guid('INFRAVM-RoleAssign${item}')
    properties: {
      mode: 'Incremental'
      roleDefinitionId: '${subscription().id}/providers/Microsoft.Authorization/roleDefinitions/c99c945f8bd14fb1a90301460aae6068'
      principalId: reference(item, '2023-10-03-preview', 'full').identity.principalId
      scope: resourceGroup().id
      description: '${substring(item,lastIndexOf(item,'/'))}- Azure Stack HCI Connected InfraVMs'
    }
  }
]
