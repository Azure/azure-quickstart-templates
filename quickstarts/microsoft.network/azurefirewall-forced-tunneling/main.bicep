@description('If left empty, no NSG rule will be added for remote access')
param sourceToRemoteAccess string = ''

@description('virtual network name to tunnel from')
param virtualNetworkName string = 'from-vnet'

@description('virtual network name to tunnel to')
param tunnelToVirtualNetworkName string = 'to-vnet'

@description('Username for the Virtual Machine.')
param adminUsername string

@description('Location for all resources, the location must support Availability Zones if required.')
param location string = resourceGroup().location

@description('Zone numbers e.g. 1,2,3.')
param availabilityZones array = []

@description('Zone numbers e.g. 1,2,3.')
param vmSize string = 'Standard_D2s_v3'

@description('Number of public IP addresses for the Azure Firewall')
@minValue(1)
@maxValue(100)
param numberOfFirewallPublicIPAddresses int = 1

@description('Type of authentication to use on the Virtual Machine. SSH key is recommended.')
@allowed([
  'sshPublicKey'
  'password'
])
param authenticationType string = 'sshPublicKey'

@description('SSH Key or password for the Virtual Machine. SSH key is recommended.')
@secure()
param adminPasswordOrKey string

var vnetAddressPrefix = '10.0.0.0/16'
var serversSubnetPrefix = '10.0.2.0/24'
var azureFirewallSubnetPrefix = '10.0.1.0/24'
var azureFirewallMgmtSubnetPrefix = '10.0.3.0/24'
var jumpboxSubnetPrefix = '10.0.0.0/24'
var nextHopIP = '10.0.1.4'
var tunnelToVnetAddressPrefix = '172.16.0.0/16'
var tunnelToAzureFirewallSubnetPrefix = '172.16.1.0/24'
var tunnelToNextHopIP = '172.16.1.4'
var tunnelToPublicIpName = 'tunnelToPIP'
var azureFirewallSubnetName = 'AzureFirewallSubnet'
var azureFirewallMgmtSubnetName = 'AzureFirewallManagementSubnet'
var jumpBoxSubnetName = 'JumpboxSubnet'
var serversSubnetName = 'ServersSubnet'
var jumpBoxPublicIPAddressName = 'JumpHostPublicIP'
var jumpBoxNsgName = 'JumpHostNSG'
var jumpBoxNicName = 'JumpHostNic'
var jumpBoxSubnetId = resourceId('Microsoft.Network/virtualNetworks/subnets', virtualNetworkName, jumpBoxSubnetName)
var serverNicName = 'ServerNic'
var serverSubnetId = resourceId('Microsoft.Network/virtualNetworks/subnets', virtualNetworkName, serversSubnetName)
var storageAccountName = '${uniqueString(resourceGroup().id)}sajumpbox'
var azfwRouteTableName = 'AzfwRouteTable'
var firewallName = 'firewall1'
var tunnelToFirewallName = 'tunnelToFirewall'
var publicIPNamePrefix = 'AzFwDataPublicIP'
var managementPublicIpName = 'AzFwManagementPublicIP'
var managementPublicIpId = resourceId('Microsoft.Network/publicIPAddresses', managementPublicIpName)
var azureFirewallSubnetId = resourceId(
  'Microsoft.Network/virtualNetworks/subnets',
  virtualNetworkName,
  azureFirewallSubnetName
)
var tunnelToAzureFirewallSubnetId = resourceId(
  'Microsoft.Network/virtualNetworks/subnets',
  tunnelToVirtualNetworkName,
  azureFirewallSubnetName
)
var azureFirewallMgmtSubnetId = resourceId(
  'Microsoft.Network/virtualNetworks/subnets',
  virtualNetworkName,
  azureFirewallMgmtSubnetName
)
var azureFirewallSubnetJSON = json('{"id": "${azureFirewallSubnetId}"}')
var linuxConfiguration = {
  disablePasswordAuthentication: true
  ssh: {
    publicKeys: [
      {
        path: '/home/${adminUsername}/.ssh/authorized_keys'
        keyData: adminPasswordOrKey
      }
    ]
  }
  patchSettings: {
    patchMode: 'AutomaticByPlatform'
  }
}
var securityRules = [
  {
    name: 'myNetworkSecurityGroupRuleSSH'
    properties: {
      protocol: 'Tcp'
      sourcePortRange: '*'
      destinationPortRange: '22'
      sourceAddressPrefix: sourceToRemoteAccess
      destinationAddressPrefix: '*'
      access: 'Allow'
      priority: 1000
      direction: 'Inbound'
    }
  }
]
var azureFirewallIpConfigurations = [
  for i in range(0, numberOfFirewallPublicIPAddresses): {
    name: 'IpConf${i}'
    properties: {
      subnet: ((i == 0) ? azureFirewallSubnetJSON : json('null'))
      publicIPAddress: {
        id: resourceId('Microsoft.Network/publicIPAddresses', concat(publicIPNamePrefix, (i + 1)))
      }
    }
  }
]

resource storageAccount 'Microsoft.Storage/storageAccounts@2021-02-01' = {
  name: storageAccountName
  location: location
  sku: {
    name: 'Standard_LRS'
  }
  kind: 'Storage'
  properties: {}
}

resource azfwRouteTable 'Microsoft.Network/routeTables@2019-04-01' = {
  name: azfwRouteTableName
  location: location
  properties: {
    disableBgpRoutePropagation: false
    routes: [
      {
        name: 'AzfwDefaultRoute'
        properties: {
          addressPrefix: '0.0.0.0/0'
          nextHopType: 'VirtualAppliance'
          nextHopIpAddress: nextHopIP
        }
      }
    ]
  }
}

resource TunnelToRouteTable 'Microsoft.Network/routeTables@2019-04-01' = {
  name: 'TunnelToRouteTable'
  location: location
  properties: {
    disableBgpRoutePropagation: false
    routes: [
      {
        name: 'TunnelToDefaultRoute'
        properties: {
          addressPrefix: '0.0.0.0/0'
          nextHopType: 'VirtualAppliance'
          nextHopIpAddress: tunnelToNextHopIP
        }
      }
    ]
  }
}

resource virtualNetwork 'Microsoft.Network/virtualNetworks@2020-07-01' = {
  name: virtualNetworkName
  location: location
  tags: {
    displayName: virtualNetworkName
  }
  properties: {
    addressSpace: {
      addressPrefixes: [
        vnetAddressPrefix
      ]
    }
    subnets: [
      {
        name: jumpBoxSubnetName
        properties: {
          addressPrefix: jumpboxSubnetPrefix
        }
      }
      {
        name: azureFirewallMgmtSubnetName
        properties: {
          addressPrefix: azureFirewallMgmtSubnetPrefix
        }
      }
      {
        name: azureFirewallSubnetName
        properties: {
          addressPrefix: azureFirewallSubnetPrefix
          routeTable: {
            id: TunnelToRouteTable.id
          }
        }
      }
      {
        name: serversSubnetName
        properties: {
          addressPrefix: serversSubnetPrefix
          routeTable: {
            id: azfwRouteTable.id
          }
        }
      }
    ]
  }
}

resource tunnelToVirtualNetwork 'Microsoft.Network/virtualNetworks@2020-07-01' = {
  name: tunnelToVirtualNetworkName
  location: location
  tags: {
    displayName: tunnelToVirtualNetworkName
  }
  properties: {
    addressSpace: {
      addressPrefixes: [
        tunnelToVnetAddressPrefix
      ]
    }
    subnets: [
      {
        name: azureFirewallSubnetName
        properties: {
          addressPrefix: tunnelToAzureFirewallSubnetPrefix
        }
      }
    ]
  }
}

resource virtualNetworkName_TunnelToPeering 'Microsoft.Network/virtualNetworks/virtualNetworkPeerings@2020-05-01' = {
  parent: virtualNetwork
  name: 'TunnelToPeering'
  location: location
  properties: {
    allowVirtualNetworkAccess: true
    allowForwardedTraffic: true
    allowGatewayTransit: false
    useRemoteGateways: false
    remoteVirtualNetwork: {
      id: tunnelToVirtualNetwork.id
    }
  }
}

resource tunnelToVirtualNetworkName_TunnelFromPeering 'Microsoft.Network/virtualNetworks/virtualNetworkPeerings@2020-05-01' = {
  parent: tunnelToVirtualNetwork
  name: 'TunnelFromPeering'
  location: location
  properties: {
    allowVirtualNetworkAccess: true
    allowForwardedTraffic: false
    allowGatewayTransit: false
    useRemoteGateways: false
    remoteVirtualNetwork: {
      id: virtualNetwork.id
    }
  }
}

resource publicIPNamePrefix_1 'Microsoft.Network/publicIPAddresses@2019-04-01' = [
  for i in range(0, numberOfFirewallPublicIPAddresses): {
    name: concat(publicIPNamePrefix, (i + 1))
    location: location
    sku: {
      name: 'Standard'
    }
    properties: {
      publicIPAllocationMethod: 'Static'
      publicIPAddressVersion: 'IPv4'
    }
  }
]

resource managementPublicIp 'Microsoft.Network/publicIPAddresses@2019-04-01' = {
  name: managementPublicIpName
  location: location
  sku: {
    name: 'Standard'
  }
  properties: {
    publicIPAllocationMethod: 'Static'
    publicIPAddressVersion: 'IPv4'
  }
}

resource tunnelToPublicIp 'Microsoft.Network/publicIPAddresses@2019-04-01' = {
  name: tunnelToPublicIpName
  location: location
  sku: {
    name: 'Standard'
  }
  properties: {
    publicIPAllocationMethod: 'Static'
    publicIPAddressVersion: 'IPv4'
  }
}

resource jumpBoxPublicIPAddress 'Microsoft.Network/publicIPAddresses@2019-04-01' = {
  name: jumpBoxPublicIPAddressName
  location: location
  properties: {
    publicIPAllocationMethod: 'Dynamic'
  }
}

resource jumpBoxNsg 'Microsoft.Network/networkSecurityGroups@2019-04-01' = {
  name: jumpBoxNsgName
  location: location
  properties: {
    securityRules: (empty(sourceToRemoteAccess) ? json('null') : securityRules)
  }
}

resource JumpBoxNic 'Microsoft.Network/networkInterfaces@2020-07-01' = {
  name: jumpBoxNicName
  location: location
  properties: {
    ipConfigurations: [
      {
        name: 'ipconfig1'
        properties: {
          privateIPAllocationMethod: 'Dynamic'
          publicIPAddress: {
            id: jumpBoxPublicIPAddress.id
          }
          subnet: {
            id: jumpBoxSubnetId
          }
        }
      }
    ]
    networkSecurityGroup: {
      id: jumpBoxNsg.id
    }
  }
  dependsOn: [
    virtualNetwork
  ]
}

resource ServerNic 'Microsoft.Network/networkInterfaces@2020-07-01' = {
  name: serverNicName
  location: location
  properties: {
    ipConfigurations: [
      {
        name: 'ipconfig1'
        properties: {
          privateIPAllocationMethod: 'Dynamic'
          subnet: {
            id: serverSubnetId
          }
        }
      }
    ]
  }
  dependsOn: [
    virtualNetwork
  ]
}

resource JumpBox 'Microsoft.Compute/virtualMachines@2020-12-01' = {
  name: 'JumpBox'
  location: location
  tags: {
    AzSecPackAutoConfigReady: 'true'
  }
  properties: {
    hardwareProfile: {
      vmSize: vmSize
    }
    storageProfile: {
      imageReference: {
        publisher: 'MicrosoftCBLMariner'
        offer: 'cbl-mariner'
        sku: 'cbl-mariner-2-gen2'
        version: 'latest'
      }
      osDisk: {
        createOption: 'FromImage'
      }
    }
    osProfile: {
      computerName: 'JumpBox'
      adminUsername: adminUsername
      adminPassword: adminPasswordOrKey
      linuxConfiguration: ((authenticationType == 'password') ? json('null') : linuxConfiguration)
    }
    networkProfile: {
      networkInterfaces: [
        {
          id: JumpBoxNic.id
        }
      ]
    }
    diagnosticsProfile: {
      bootDiagnostics: {
        enabled: true
        storageUri: storageAccount.properties.primaryEndpoints.blob
      }
    }
  }
}

resource Server 'Microsoft.Compute/virtualMachines@2020-12-01' = {
  name: 'Server'
  location: location
  tags: {
    AzSecPackAutoConfigReady: 'true'
  }
  properties: {
    hardwareProfile: {
      vmSize: vmSize
    }
    storageProfile: {
      imageReference: {
        publisher: 'MicrosoftCBLMariner'
        offer: 'cbl-mariner'
        sku: 'cbl-mariner-2-gen2'
        version: 'latest'
      }
      osDisk: {
        createOption: 'FromImage'
      }
    }
    osProfile: {
      computerName: 'Server'
      adminUsername: adminUsername
      adminPassword: adminPasswordOrKey
      linuxConfiguration: ((authenticationType == 'password') ? json('null') : linuxConfiguration)
    }
    networkProfile: {
      networkInterfaces: [
        {
          id: ServerNic.id
        }
      ]
    }
    diagnosticsProfile: {
      bootDiagnostics: {
        enabled: true
        storageUri: storageAccount.properties.primaryEndpoints.blob
      }
    }
  }
}

resource firewall 'Microsoft.Network/azureFirewalls@2020-07-01' = {
  name: firewallName
  location: location
  zones: ((length(availabilityZones) == 0) ? json('null') : availabilityZones)
  properties: {
    ipConfigurations: azureFirewallIpConfigurations
    managementIpConfiguration: {
      name: 'ManagementIpConf'
      properties: {
        subnet: {
          id: azureFirewallMgmtSubnetId
        }
        publicIPAddress: {
          id: managementPublicIpId
        }
      }
    }
    applicationRuleCollections: [
      {
        name: 'appRc1'
        properties: {
          priority: 101
          action: {
            type: 'Allow'
          }
          rules: [
            {
              name: 'appRule1'
              protocols: [
                {
                  port: '80'
                  protocolType: 'http'
                }
                {
                  port: '443'
                  protocolType: 'https'
                }
              ]
              targetFqdns: [
                '*'
              ]
            }
          ]
        }
      }
    ]
    networkRuleCollections: [
      {
        name: 'netRc1'
        properties: {
          priority: 200
          action: {
            type: 'Allow'
          }
          rules: [
            {
              name: 'netRule1'
              protocols: [
                'TCP'
              ]
              sourceAddresses: [
                '10.0.2.0/24'
              ]
              destinationAddresses: [
                '*'
              ]
              destinationPorts: [
                '*'
              ]
            }
          ]
        }
      }
    ]
  }
  dependsOn: [
    virtualNetwork
    publicIPNamePrefix_1
  ]
}

resource tunnelToFirewall 'Microsoft.Network/azureFirewalls@2020-07-01' = {
  name: tunnelToFirewallName
  location: location
  zones: ((length(availabilityZones) == 0) ? json('null') : availabilityZones)
  properties: {
    ipConfigurations: [
      {
        name: 'tunnelToPIP'
        properties: {
          publicIPAddress: {
            id: tunnelToPublicIp.id
          }
          subnet: {
            id: tunnelToAzureFirewallSubnetId
          }
        }
      }
    ]
    applicationRuleCollections: [
      {
        name: 'appRc1'
        properties: {
          priority: 101
          action: {
            type: 'Allow'
          }
          rules: [
            {
              name: 'appRule1'
              protocols: [
                {
                  port: '80'
                  protocolType: 'http'
                }
                {
                  port: '443'
                  protocolType: 'https'
                }
              ]
              targetFqdns: [
                '*microsoft.com'
              ]
            }
          ]
        }
      }
    ]
    networkRuleCollections: [
      {
        name: 'netRc1'
        properties: {
          priority: 200
          action: {
            type: 'Allow'
          }
          rules: [
            {
              name: 'netRule1'
              protocols: [
                'TCP'
              ]
              sourceAddresses: [
                '10.0.1.0/24'
              ]
              destinationAddresses: [
                '*'
              ]
              destinationPorts: [
                '8000-8999'
              ]
            }
          ]
        }
      }
    ]
  }
  dependsOn: [
    tunnelToVirtualNetwork
  ]
}
