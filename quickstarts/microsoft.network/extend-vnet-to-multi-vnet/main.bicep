@description('Shared key for the VNET connection.')
param sharedKey string

@description('Name of the VNET.')
param vnetName string

@description('Location of the VNET.')
param vnetLocation string

@description('Location of the existing VNET.')
param existingVnetLocation string

@description('ID of the existing gateway.')
param existingGatewayId string

@description('Name of the gateway subnet.')
param gatewaySubnetName string = 'GatewaySubnet'

var vnetName_var = '${vnetName}-vnet'
var pipName = '${vnetName}-pip'
var gatewayName = '${vnetName}-gw'

resource vnet 'Microsoft.Network/virtualNetworks@2020-11-01' = {
  name: vnetName_var
  location: vnetLocation
  properties: {
    addressSpace: {
      addressPrefixes: [
        '10.0.0.0/16'
      ]
    }
    subnets: [
      {
        name: '${vnetName_var}-subnet'
        properties: {
          addressPrefix: '10.0.0.0/24'
          privateEndpointNetworkPolicies: 'Enabled'
          privateLinkServiceNetworkPolicies: 'Enabled'
        }
      }
      {
        name: gatewaySubnetName
        properties: {
          addressPrefix: '10.0.1.0/24'
          privateEndpointNetworkPolicies: 'Enabled'
          privateLinkServiceNetworkPolicies: 'Enabled'
        }
      }
    ]
    enableDdosProtection: false
  }
}

resource pip 'Microsoft.Network/publicIPAddresses@2020-11-01' = {
  name: pipName
  location: vnetLocation
  properties: {
    publicIPAllocationMethod: 'Dynamic'
  }
}

resource gateway 'Microsoft.Network/virtualNetworkGateways@2020-11-01' = {
  name: gatewayName
  location: vnetLocation
  properties: {
    enablePrivateIpAddress: false
    ipConfigurations: [
      {
        name: 'default'
        properties: {
          privateIPAllocationMethod: 'Dynamic'
          publicIPAddress: {
            id: resourceId('Microsoft.Network/publicIPAddresses', pipName)
          }
          subnet: {
            id: resourceId('Microsoft.Network/virtualNetworks/subnets', vnetName_var, gatewaySubnetName)
          }
        }
      }
    ]
    gatewayType: 'Vpn'
    vpnType: 'RouteBased'
    vpnGatewayGeneration: 'Generation1'
  }
  dependsOn: [
    vnet
  ]
}

resource connection 'Microsoft.Network/connections@2020-11-01' = {
  name: 'connection'
  location: existingVnetLocation
  properties: {
    virtualNetworkGateway1: {
      id: existingGatewayId
    }
    virtualNetworkGateway2: {
      id: gateway.id
    }
    connectionType: 'Vnet2Vnet'
    connectionProtocol: 'IKEv2'
    routingWeight: 0
    sharedKey: sharedKey
    enableBgp: false
    useLocalAzureIpAddress: false
    usePolicyBasedTrafficSelectors: false
    expressRouteGatewayBypass: false
    dpdTimeoutSeconds: 45
    connectionMode: 'Default'
  }
}
