param arcNodeResourceIds1 array

resource DMR_arcNodeResourceIds1 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
  for item in arcNodeResourceIds1: {
    name: guid('DMR-${item}')
    properties: {
      mode: 'Incremental'
      roleDefinitionId: '${subscription().id}/providers/Microsoft.Authorization/roleDefinitions/865ae368-6a45-4bd1-8fbf-0d5151f56fc1'
      principalId: reference(item, '2023-10-03-preview', 'full').identity.principalId
      scope: resourceGroup().id
      description: '${substring(item,lastIndexOf(item,'/'))}- Azure Stack HCI Device Management Role'
    }
  }
]
