@description('Name of the existing AML workspace to create the linked service.')
param amlWorkspaceName string

@description('Name of the LinkedService')
param linkName string = 'link1'

@description('ResourceId of the existing Synapse workspace which you want to link to the aml workspace by linked service.')
param synapseWorkspaceResourceId string

@description('Spark pools you want to attach to the aml workspace, in such format: [ {"computeName":"compute1", "poolName":"sparkPool1"}, ... ]. Pool name is the name of spark pool shown in Synapse workspace, while compute name is the alias for this pool after it is attached to aml workspace.')
param sparkPools array

@description('Location(aka region) of the LinkedService')
@allowed([
  'australiaeast'
  'brazilsouth'
  'canadacentral'
  'centralindia'
  'centralus'
  'eastasia'
  'eastus'
  'eastus2'
  'francecentral'
  'japaneast'
  'koreacentral'
  'northcentralus'
  'northeurope'
  'southcentralus'
  'southeastasia'
  'uksouth'
  'westcentralus'
  'westeurope'
  'westus'
  'westus2'
])
param location string

var synapseWorkspaceName = substring(synapseWorkspaceResourceId, (lastIndexOf(synapseWorkspaceResourceId, '/') + 1))

resource linkedService 'Microsoft.MachineLearningServices/workspaces/linkedServices@2020-09-01-preview' = {
  name: concat(amlWorkspaceName, '/', linkName)
  location: location
  identity: {
    type: 'SystemAssigned'
  }
  properties: {
    linkedServiceResourceId: synapseWorkspaceResourceId
  }
}

resource poolCopy 'Microsoft.MachineLearningServices/workspaces/computes@2018-11-19' = [
  for item in sparkPools: {
    name: concat(amlWorkspaceName, '/', item.computeName)
    location: location
    properties: {
      resourceId: resourceId(
        reference(synapseWorkspaceResourceId, '2019-06-01-preview', 'Full').subscriptionId,
        reference(synapseWorkspaceResourceId, '2019-06-01-preview', 'Full').resourceGroupName,
        'Microsoft.Synapse/workspaces/bigDataPools',
        synapseWorkspaceName,
        item.poolName
      )
      computeType: 'SynapseSpark'
    }
  }
]

@description('PrincipalId of the SAI(System Assigned Identity) of the LinkedService, please use this to asssign roles.')
output SaiPrincipalId string = reference(linkName, '2020-04-01-preview', 'Full').identity.principalId
