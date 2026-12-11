@description('The prefix of the HDInsight cluster name.')
param clusterNamePrefix string

@description('These credentials can be used to remotely access the cluster.')
param sshUserName string

@description('Region for the first vNet.')
param Vnet1Region string

@description('Region for the second vNet. This should be in another Azure region from the first vNet.')
param Vnet2Region string

@description('Type of authentication to use on the Virtual Machine. SSH key is recommended.')
@allowed([
  'sshPublicKey'
  'password'
])
param authenticationType string = 'sshPublicKey'

@description('SSH Key or password for the Virtual Machine. SSH key is recommended.')
@secure()
param adminPasswordOrKey string

@description('This is the Unbuntu DNS node Azure Virtual Machine size, and will affect the cost. If you don\'t know, just leave the default value.')
param UnbuntuNodeVirtualMachineSize string = 'Standard_D4_v3'

var Ubuntu = {
  publisher: 'Canonical'
  offer: 'UbuntuServer'
  sku: '16.04.0-LTS'
  version: 'latest'
}
var vNet1 = {
  name: '${clusterNamePrefix}-vnet1'
  location: Vnet1Region
  addressSpacePrefix: '10.1.0.0/16'
  subnetName: 'subnet1'
  subnetPrefix: '10.1.0.0/24'
  gatewaySubnetName: 'GatewaySubnet'
  gatewaySubnetPrefix: '10.1.255.0/27'
  vpnGatewayName: 'vnet1gw'
  vpnGatewayIP: 'vnet1gwip'
  dnsName: 'vnet1DNS'
  dnsNICName: 'vnet1DNSNIC'
  dnsIPName: 'vnet1DNSPublicIP'
  dnsIPAddress: '10.1.0.4'
}
var vNet2 = {
  name: '${clusterNamePrefix}-vnet2'
  location: Vnet2Region
  addressSpacePrefix: '10.2.0.0/16'
  subnetName: 'subnet1'
  subnetPrefix: '10.2.0.0/24'
  gatewaySubnetName: 'GatewaySubnet'
  gatewaySubnetPrefix: '10.2.255.0/27'
  vpnGatewayName: 'vnet2gw'
  vpnGatewayIP: 'vnet2gwip'
  dnsName: 'vnet2DNS'
  dnsNICName: 'vnet2DNSNIC'
  dnsIPName: 'vnet2DNSPublicIP'
  dnsIPAddress: '10.2.0.4'
}
var vpnConnections = {
  name1: 'vnet1tovnet2'
  name2: 'vnet2tovnet1'
  sharedKey: 'A1b2C3D4'
}
var linuxConfiguration = {
  disablePasswordAuthentication: true
  ssh: {
    publicKeys: [
      {
        path: '/home/${sshUserName}/.ssh/authorized_keys'
        keyData: adminPasswordOrKey
      }
    ]
  }
}
var networkSecurityGroupName = 'vNet1-subnet1-nsg'
var networkSecurityGroupName2 = 'vNet2-subnet1-nsg'

resource networkSecurityGroup 'Microsoft.Network/networkSecurityGroups@2020-04-01' = {
  name: networkSecurityGroupName
  location: vNet1.location
  properties: {}
}

resource networkSecurityGroup2 'Microsoft.Network/networkSecurityGroups@2020-04-01' = {
  name: networkSecurityGroupName2
  location: vNet2.location
  properties: {}
}

resource firstVirtualNetwork 'Microsoft.Network/virtualNetworks@2020-04-01' = {
  name: vNet1.name
  location: vNet1.location
  properties: {
    addressSpace: {
      addressPrefixes: [
        vNet1.addressSpacePrefix
      ]
    }
    dhcpOptions: {
      dnsServers: [
        vNet1.dnsIPAddress
      ]
    }
    subnets: [
      {
        name: vNet1.subnetName
        properties: {
          addressPrefix: vNet1.subnetPrefix
          networkSecurityGroup: {
            id: networkSecurityGroup.id
          }
        }
      }
      {
        name: vNet1.gatewaySubnetName
        properties: {
          addressPrefix: vNet1.gatewaySubnetPrefix
        }
      }
    ]
  }
}

resource firstGatewayPublicIp 'Microsoft.Network/publicIPAddresses@2020-04-01' = {
  name: vNet1.vpnGatewayIP
  location: vNet1.location
  properties: {
    publicIPAllocationMethod: 'Dynamic'
  }
}

resource firstGateway 'Microsoft.Network/virtualNetworkGateways@2020-04-01' = {
  name: vNet1.vpnGatewayName
  location: vNet1.location
  properties: {
    gatewayType: 'Vpn'
    vpnType: 'RouteBased'
    sku: {
      name: 'Basic'
      tier: 'Basic'
    }
    ipConfigurations: [
      {
        name: 'default'
        properties: {
          privateIPAllocationMethod: 'Dynamic'
          subnet: {
            id: resourceId('Microsoft.Network/virtualNetworks/subnets', vNet1.name, vNet1.gatewaySubnetName)
          }
          publicIpAddress: {
            id: firstGatewayPublicIp.id
          }
        }
      }
    ]
  }
  dependsOn: [
    firstVirtualNetwork
  ]
}

resource secondVirtualNetwork 'Microsoft.Network/virtualNetworks@2020-04-01' = {
  name: vNet2.name
  location: vNet2.location
  properties: {
    addressSpace: {
      addressPrefixes: [
        vNet2.addressSpacePrefix
      ]
    }
    dhcpOptions: {
      dnsServers: [
        vNet2.dnsIPAddress
      ]
    }
    subnets: [
      {
        name: vNet2.subnetName
        properties: {
          addressPrefix: vNet2.subnetPrefix
          networkSecurityGroup: {
            id: networkSecurityGroup2.id
          }
        }
      }
      {
        name: vNet2.gatewaySubnetName
        properties: {
          addressPrefix: vNet2.gatewaySubnetPrefix
        }
      }
    ]
  }
}

resource secondGatewayPublicIp 'Microsoft.Network/publicIPAddresses@2020-04-01' = {
  name: vNet2.vpnGatewayIP
  location: vNet2.location
  properties: {
    publicIPAllocationMethod: 'Dynamic'
  }
}

resource secondGateway 'Microsoft.Network/virtualNetworkGateways@2020-04-01' = {
  name: vNet2.vpnGatewayName
  location: vNet2.location
  properties: {
    gatewayType: 'Vpn'
    vpnType: 'RouteBased'
    sku: {
      name: 'Basic'
      tier: 'Basic'
    }
    ipConfigurations: [
      {
        name: 'default'
        properties: {
          privateIPAllocationMethod: 'Dynamic'
          subnet: {
            id: resourceId('Microsoft.Network/virtualNetworks/subnets', vNet2.name, vNet2.gatewaySubnetName)
          }
          publicIpAddress: {
            id: secondGatewayPublicIp.id
          }
        }
      }
    ]
  }
  dependsOn: [
    secondVirtualNetwork
  ]
}

resource firstVpnConnection 'Microsoft.Network/connections@2020-04-01' = {
  name: vpnConnections.name1
  location: vNet1.location
  properties: {
    connectionType: 'Vnet2Vnet'
    virtualNetworkGateway1: {
      id: firstGateway.id
    }
    virtualNetworkGateway2: {
      id: secondGateway.id
    }
    sharedKey: vpnConnections.sharedKey
    routingWeight: 0
    enableBgp: false
    usePolicyBasedTrafficSelectors: false
  }
}

resource secondVpnConnection 'Microsoft.Network/connections@2020-04-01' = {
  name: vpnConnections.name2
  location: vNet2.location
  properties: {
    connectionType: 'Vnet2Vnet'
    virtualNetworkGateway1: {
      id: secondGateway.id
    }
    virtualNetworkGateway2: {
      id: firstGateway.id
    }
    sharedKey: vpnConnections.sharedKey
    routingWeight: 0
    enableBgp: false
    usePolicyBasedTrafficSelectors: false
  }
}

resource firstDnsPublicIp 'Microsoft.Network/publicIPAddresses@2020-04-01' = {
  name: vNet1.dnsIPName
  location: vNet1.location
  properties: {
    publicIPAllocationMethod: 'Dynamic'
  }
}

resource firstDnsNic 'Microsoft.Network/networkInterfaces@2020-04-01' = {
  name: vNet1.dnsNICName
  location: vNet1.location
  properties: {
    ipConfigurations: [
      {
        name: 'ipconfig1'
        properties: {
          privateIPAllocationMethod: 'Dynamic'
          publicIPAddress: {
            id: firstDnsPublicIp.id
          }
          subnet: {
            id: resourceId('Microsoft.Network/virtualNetworks/subnets', vNet1.name, vNet1.subnetName)
          }
        }
      }
    ]
  }
  dependsOn: [
    firstVirtualNetwork
  ]
}

resource firstDnsVm 'Microsoft.Compute/virtualMachines@2019-12-01' = {
  name: vNet1.dnsName
  location: vNet1.location
  properties: {
    hardwareProfile: {
      vmSize: UnbuntuNodeVirtualMachineSize
    }
    osProfile: {
      computerName: vNet1.dnsName
      adminUsername: sshUserName
      adminPassword: adminPasswordOrKey
      linuxConfiguration: ((authenticationType == 'password') ? json('null') : linuxConfiguration)
    }
    storageProfile: {
      imageReference: Ubuntu
      osDisk: {
        createOption: 'FromImage'
      }
    }
    networkProfile: {
      networkInterfaces: [
        {
          id: firstDnsNic.id
        }
      ]
    }
  }
}

resource secondDnsPublicIp 'Microsoft.Network/publicIPAddresses@2020-04-01' = {
  name: vNet2.dnsIPName
  location: vNet2.location
  properties: {
    publicIPAllocationMethod: 'Dynamic'
  }
}

resource secondDnsNic 'Microsoft.Network/networkInterfaces@2020-04-01' = {
  name: vNet2.dnsNICName
  location: vNet2.location
  properties: {
    ipConfigurations: [
      {
        name: 'ipconfig1'
        properties: {
          privateIPAllocationMethod: 'Dynamic'
          publicIPAddress: {
            id: secondDnsPublicIp.id
          }
          subnet: {
            id: resourceId('Microsoft.Network/virtualNetworks/subnets', vNet2.name, vNet2.subnetName)
          }
        }
      }
    ]
  }
  dependsOn: [
    secondVirtualNetwork
  ]
}

resource secondDnsVm 'Microsoft.Compute/virtualMachines@2019-12-01' = {
  name: vNet2.dnsName
  location: vNet2.location
  properties: {
    hardwareProfile: {
      vmSize: UnbuntuNodeVirtualMachineSize
    }
    osProfile: {
      computerName: vNet2.dnsName
      adminUsername: sshUserName
      adminPassword: adminPasswordOrKey
      linuxConfiguration: ((authenticationType == 'password') ? json('null') : linuxConfiguration)
    }
    storageProfile: {
      imageReference: Ubuntu
      osDisk: {
        createOption: 'FromImage'
      }
    }
    networkProfile: {
      networkInterfaces: [
        {
          id: secondDnsNic.id
        }
      ]
    }
  }
}

output vnet1 object = reference(resourceId('Microsoft.Network/virtualNetworks', vNet1.name))
output vnet2 object = reference(resourceId('Microsoft.Network/virtualNetworks', vNet2.name))
