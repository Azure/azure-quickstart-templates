@description('Location where first VNET, Gateway, PublicIP and Connection will be deployed.')
param location1 string

@description('Location where second VNET, Gateway, PublicIP and Connection will be deployed.')
param location2 string

@description('Name of the first VNET.')
param virtualNetworkName1 string

@description('Address space for the first VNET.')
param addressPrefix1 string

@description('Name of the first subnet in the first VNET. Please note, an additional subnet called GatewaySubnet will be created where the VirtualNetworkGateway will be deployed. The name of that subnet must not be changed from GatewaySubnet.')
param subnet1Name1 string = 'Subnet-1'

@description('The prefix for the first subnet in the first VNET.')
param subnet1Prefix1 string

@description('The prefix for the GatewaySubnet where the first VirtualNetworkGateway will be deployed. This must be at least /29.')
param gatewaySubnetPrefix1 string

@description('The name of the PublicIP attached to the first VirtualNetworkGateway.')
param gatewayPublicIPName1 string

@description('The name of the first VirtualNetworkGateway.')
param gatewayName1 string

@description('The name of the first connection, connecting the first VirtualNetworkGateway to the second VirtualNetworkGateway.')
param connectionName1 string

@description('Name of the second VNET.')
param virtualNetworkName2 string

@description('Address space for the second VNET.')
param addressPrefix2 string

@description('Name of the first subnet in the second VNET. Please note, an additional subnet called GatewaySubnet will be created where the VirtualNetworkGateway will be deployed. The name of that subnet must not be changed from GatewaySubnet.')
param subnet1Name2 string = 'Subnet-1'

@description('The prefix for the first subnet in the second VNET.')
param subnet1Prefix2 string

@description('The prefix for the GatewaySubnet where the second VirtualNetworkGateway will be deployed. This must be at least /29.')
param gatewaySubnetPrefix2 string

@description('The name of the PublicIP attached to the second VirtualNetworkGateway.')
param gatewayPublicIPName2 string

@description('The name of the second VirtualNetworkGateway.')
param gatewayName2 string

@description('The name of the second connection, connecting the second VirtualNetworkGateway to the first VirtualNetworkGateway.')
param connectionName2 string

@description('The shared key used to establish connection between the two VirtualNetworkGateways.')
param sharedKey string

resource virtualNetwork1 'Microsoft.Network/virtualNetworks@2020-05-01' = {
  name: virtualNetworkName1
  location: location1
  properties: {
    addressSpace: {
      addressPrefixes: [
        addressPrefix1
      ]
    }
    subnets: [
      {
        name: subnet1Name1
        properties: {
          addressPrefix: subnet1Prefix1
        }
      }
      {
        name: 'GatewaySubnet'
        properties: {
          addressPrefix: gatewaySubnetPrefix1
        }
      }
    ]
  }
}

resource virtualNetwork2 'Microsoft.Network/virtualNetworks@2020-05-01' = {
  name: virtualNetworkName2
  location: location2
  properties: {
    addressSpace: {
      addressPrefixes: [
        addressPrefix2
      ]
    }
    subnets: [
      {
        name: subnet1Name2
        properties: {
          addressPrefix: subnet1Prefix2
        }
      }
      {
        name: 'GatewaySubnet'
        properties: {
          addressPrefix: gatewaySubnetPrefix2
        }
      }
    ]
  }
}

resource gatewayPublicIP1 'Microsoft.Network/publicIPAddresses@2020-05-01' = {
  name: gatewayPublicIPName1
  location: location1
  properties: {
    publicIPAllocationMethod: 'Dynamic'
  }
}

resource gatewayPublicIP2 'Microsoft.Network/publicIPAddresses@2020-05-01' = {
  name: gatewayPublicIPName2
  location: location2
  properties: {
    publicIPAllocationMethod: 'Dynamic'
  }
}

resource gateway1 'Microsoft.Network/virtualNetworkGateways@2020-05-01' = {
  name: gatewayName1
  location: location1
  properties: {
    ipConfigurations: [
      {
        properties: {
          privateIPAllocationMethod: 'Dynamic'
          subnet: {
            id: resourceId('Microsoft.Network/virtualNetworks/subnets', virtualNetworkName1, 'GatewaySubnet')
          }
          publicIPAddress: {
            id: gatewayPublicIP1.id
          }
        }
        name: 'vnetGatewayConfig1'
      }
    ]
    gatewayType: 'Vpn'
    vpnType: 'RouteBased'
    enableBgp: false
  }
  dependsOn: [
    virtualNetwork1
  ]
}

resource gateway2 'Microsoft.Network/virtualNetworkGateways@2020-05-01' = {
  name: gatewayName2
  location: location2
  properties: {
    ipConfigurations: [
      {
        properties: {
          privateIPAllocationMethod: 'Dynamic'
          subnet: {
            id: resourceId('Microsoft.Network/virtualNetworks/subnets', virtualNetworkName2, 'GatewaySubnet')
          }
          publicIPAddress: {
            id: gatewayPublicIP2.id
          }
        }
        name: 'vnetGatewayConfig2'
      }
    ]
    gatewayType: 'Vpn'
    vpnType: 'RouteBased'
    enableBgp: false
  }
  dependsOn: [
    virtualNetwork2
  ]
}

resource connection1 'Microsoft.Network/connections@2020-05-01' = {
  name: connectionName1
  location: location1
  properties: {
    virtualNetworkGateway1: {
      id: gateway1.id
    }
    virtualNetworkGateway2: {
      id: gateway2.id
    }
    connectionType: 'Vnet2Vnet'
    routingWeight: 3
    sharedKey: sharedKey
  }
}

resource connection2 'Microsoft.Network/connections@2020-05-01' = {
  name: connectionName2
  location: location2
  properties: {
    virtualNetworkGateway1: {
      id: gateway2.id
    }
    virtualNetworkGateway2: {
      id: gateway1.id
    }
    connectionType: 'Vnet2Vnet'
    routingWeight: 3
    sharedKey: sharedKey
  }
}
