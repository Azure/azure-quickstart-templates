@description('The name of the Managed Cluster resource.')
param resourceName string

@description('The Azure location of the AKS resource.')
param location string = resourceGroup().location

@description('Optional DNS prefix to use with hosted Kubernetes API server FQDN.')
param dnsPrefix string

@description('Disk size (in GB) to provision for each of the agent pool nodes. This value ranges from 0 to 1023. Specifying 0 will apply the default disk size for that agentVMSize.')
@minValue(0)
@maxValue(1023)
param osDiskSizeGB int = 0

@description('The number of agent nodes for the cluster. Production workloads have a recommended minimum of 3.')
@minValue(1)
@maxValue(50)
param agentCount int = 3

@description('The size of the Virtual Machine.')
param agentVMSize string = 'Standard_D2_v3'

@description('Oject ID against which the Network Contributor roles will be assigned on the subnet')
param existingServicePrincipalObjectId string

@description('Client ID (used by cloudprovider)')
param existingServicePrincipalClientId string

@description('The type of operating system.')
@allowed([
  'Linux'
])
param osType string = 'Linux'

@description('The version of Kubernetes.')
param kubernetesVersion string = '1.21.1'

@description('boolean flag to turn on and off of http application routing')
param enableHttpApplicationRouting bool = false

@description('Network plugin used for building Kubernetes network.')
@allowed([
  'azure'
  'kubenet'
])
param networkPlugin string = 'azure'

@description('Maximum number of pods that can run on a node.')
param maxPods int = 30

@description('Boolean flag to turn on and off of RBAC')
param enableRBAC bool = true

@description('Built-in role to assign')
@allowed([
  'Owner'
  'Contributor'
  'Reader'
])
param builtInRoleType string

@description('Name of an existing VNET that will contain this AKS deployment.')
param existingVirtualNetworkName string

@description('Name of the existing VNET resource group')
param existingVirtualNetworkResourceGroup string

@description('Subnet name that will contain the App Service Environment')
param existingSubnetName string

@description('A CIDR notation IP range from which to assign service cluster IPs.')
param serviceCidr string = '10.0.0.0/16'

@description('Containers DNS server IP address.')
param dnsServiceIP string = '10.0.0.10'

@description('A CIDR notation IP for Docker bridge.')
param dockerBridgeCidr string = '172.17.0.1/16'

var builtInRole = {
  Owner: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '8e3af657-a8ff-443c-a75c-2fe8c4bcb635')
  Contributor: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', 'b24988ac-6180-42a0-ab88-20f7382dd24c')
  Reader: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', 'acdd72a7-3385-48ef-bd42-f606fba81ae7')
}
var vnetSubnetId = resourceId(
  existingVirtualNetworkResourceGroup,
  'Microsoft.Network/virtualNetworks/subnets',
  existingVirtualNetworkName,
  existingSubnetName
)

module ClusterSubnetRoleAssignmentDeployment './nested_ClusterSubnetRoleAssignmentDeployment.bicep' = {
  name: 'ClusterSubnetRoleAssignmentDeployment'
  scope: resourceGroup(existingVirtualNetworkResourceGroup)
  params: {
    roleAssignmentGuid: guid(resourceGroup().id, deployment().name)
    variables_builtInRole_parameters_builtInRoleType: builtInRole
    variables_vnetSubnetId: vnetSubnetId
    existingVirtualNetworkName: existingVirtualNetworkName
    existingSubnetName: existingSubnetName
    builtInRoleType: builtInRoleType
    existingServicePrincipalObjectId: existingServicePrincipalObjectId
  }
}

resource resource 'Microsoft.ContainerService/managedClusters@2020-07-01' = {
  name: resourceName
  location: location
  identity: {
    type: 'SystemAssigned'
  }
  properties: {
    kubernetesVersion: kubernetesVersion
    enableRBAC: enableRBAC
    dnsPrefix: dnsPrefix
    addonProfiles: {
      httpApplicationRouting: {
        enabled: enableHttpApplicationRouting
      }
    }
    agentPoolProfiles: [
      {
        name: 'agentpool'
        osDiskSizeGB: osDiskSizeGB
        count: agentCount
        vmSize: agentVMSize
        osType: osType
        storageProfile: 'ManagedDisks'
        vnetSubnetID: vnetSubnetId
        maxPods: maxPods
        mode: 'System'
      }
    ]
    servicePrincipalProfile: {
      clientId: existingServicePrincipalClientId
    }
    networkProfile: {
      networkPlugin: networkPlugin
      serviceCidr: serviceCidr
      dnsServiceIP: dnsServiceIP
      dockerBridgeCidr: dockerBridgeCidr
    }
  }
  dependsOn: [
    ClusterSubnetRoleAssignmentDeployment
  ]
}

output controlPlaneFQDN string = resource.properties.fqdn
