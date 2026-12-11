param clusterName string = concat('kusto', uniqueString(resourceGroup().id))
param dataManagementPublicIpName string = 'dm-pip'
param enginePublicIpName string = 'engine-pip'

@description('Location for all resources.')
param location string = resourceGroup().location
param skuName string = 'Standard_D8_v3'
param skuTier string = 'Standard'
param subnetName string = 'subnet'
param virtualNetworkName string = 'vnet'

var dataManagementPublicIpId = dataManagementPublicIp.id
var enginePublicIpId = clusterEnginePublicIp.id
var nsgName = 'azureDataExplorerNsg'
var nsgId = nsg.id
var routeTableName = 'azureDataExplorerRt'
var routeTableId = routeTable.id
var publicIpAllocationMethod = 'Static'
var subnetId = resourceId('Microsoft.Network/virtualNetworks/subnets', virtualNetworkName, subnetName)
var vnetId = virtualNetwork.id

resource cluster 'Microsoft.Kusto/Clusters@2020-06-14' = {
  sku: {
    name: skuName
    tier: skuTier
  }
  name: clusterName
  location: location
  properties: {
    virtualNetworkConfiguration: {
      subnetId: subnetId
      enginePublicIpId: enginePublicIpId
      dataManagementPublicIpId: dataManagementPublicIpId
    }
  }
  dependsOn: [
    clusterEnginePublicIp
    dataManagementPublicIp
    virtualNetwork
  ]
}

resource nsg 'Microsoft.Network/networkSecurityGroups@2020-05-01' = {
  name: nsgName
  location: location
}

resource routeTable 'Microsoft.Network/routeTables@2020-05-01' = {
  name: routeTableName
  location: location
}

resource dataManagementPublicIp 'Microsoft.Network/publicIPAddresses@2020-05-01' = {
  name: dataManagementPublicIpName
  sku: {
    name: 'Standard'
  }
  location: location
  properties: {
    publicIPAllocationMethod: publicIpAllocationMethod
    publicIPAddressVersion: 'IPv4'
  }
}

resource clusterEnginePublicIp 'Microsoft.Network/publicIPAddresses@2020-05-01' = {
  name: enginePublicIpName
  sku: {
    name: 'Standard'
  }
  location: location
  properties: {
    publicIPAllocationMethod: publicIpAllocationMethod
    publicIPAddressVersion: 'IPv4'
  }
}

resource virtualNetwork 'Microsoft.Network/virtualNetworks@2020-05-01' = {
  name: virtualNetworkName
  location: location
  properties: {
    addressSpace: {
      addressPrefixes: [
        '10.0.0.0/16'
      ]
    }
    subnets: [
      {
        name: subnetName
        properties: {
          addressPrefix: '10.0.0.0/20'
          networkSecurityGroup: {
            id: nsgId
          }
          routeTable: {
            id: routeTableId
          }
          delegations: [
            {
              name: 'AzureDataExplorer'
              properties: {
                serviceName: 'Microsoft.Kusto/clusters'
              }
            }
          ]
        }
      }
    ]
  }
}
