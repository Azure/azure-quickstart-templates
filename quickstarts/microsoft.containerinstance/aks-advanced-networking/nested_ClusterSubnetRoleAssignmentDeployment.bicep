param roleAssignmentGuid string
param variables_builtInRole_parameters_builtInRoleType object
param variables_vnetSubnetId string

@description('Name of an existing VNET that will contain this AKS deployment.')
param existingVirtualNetworkName string

@description('Subnet name that will contain the App Service Environment')
param existingSubnetName string

@description('Built-in role to assign')
@allowed([
  'Owner'
  'Contributor'
  'Reader'
])
param builtInRoleType string

@description('Oject ID against which the Network Contributor roles will be assigned on the subnet')
param existingServicePrincipalObjectId string

resource existingVirtualNetworkName_existingSubnetName_Microsoft_Authorization_id_name 'Microsoft.Network/virtualNetworks/subnets/providers/roleAssignments@2020-04-01-preview' = {
  name: '${existingVirtualNetworkName}/${existingSubnetName}/Microsoft.Authorization/${roleAssignmentGuid}'
  properties: {
    roleDefinitionId: variables_builtInRole_parameters_builtInRoleType[builtInRoleType]
    principalId: existingServicePrincipalObjectId
    scope: variables_vnetSubnetId
  }
}
