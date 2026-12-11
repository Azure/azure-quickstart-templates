param hciResourceProviderObjectID1 string

resource HCIRP_id_hciResourceProviderObjectID1 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid('HCIRP-${resourceGroup().id}${hciResourceProviderObjectID1}')
  properties: {
    mode: 'Incremental'
    roleDefinitionId: '${subscription().id}/providers/Microsoft.Authorization/roleDefinitions/f5819b54-e033-4d82-ac66-4fec3cbf3f4c'
    principalId: hciResourceProviderObjectID1
    scope: resourceGroup().id
    description: 'Azure Connected Machine Resource Manager role assignment to HCI Resource Provider'
  }
}
