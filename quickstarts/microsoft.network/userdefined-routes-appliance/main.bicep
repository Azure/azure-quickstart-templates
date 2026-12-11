@description('Username for the Virtual Machine.')
param adminUsername string

@description('Password for the Virtual Machine.')
@secure()
param adminPassword string

@description('Unique DNS Prefix for the Public IP used to access the Virtual Machine.')
param uniqueDnsPrefixForVM string

@description('VM Name Prefix for the Virtual Machine.')
param vmNamePrefix string = 'Dynamic'

@description('VM size')
param vmsize string = 'Standard_A2'

@description('Type of public IP address')
@allowed([
  'Dynamic'
  'Static'
])
param publicIPAddressType string = 'Dynamic'

@description('The Windows version for the VM. This will pick a fully patched image of this given Windows version. Allowed values: 2008-R2-SP1, 2012-Datacenter, 2012-R2-Datacenter.')
@allowed([
  '2008-R2-SP1'
  '2012-Datacenter'
  '2012-R2-Datacenter'
])
param windowsOSVersion string = '2012-R2-Datacenter'

@description('Location for all resources.')
param location string = resourceGroup().location

var imagePublisher = 'MicrosoftWindowsServer'
var imageOffer = 'WindowsServer'
var VNetName = 'Contoso_Network'
var Subnet1Name = 'FrontendSubnet'
var Subnet2Name = 'NVASubnet'
var Subnet3Name = 'BackendSubnet'
var VNetAddressPrefix = '10.1.0.0/16'
var Subnet1Prefix = '10.1.0.0/24'
var Subnet2Prefix = '10.1.1.0/24'
var Subnet3Prefix = '10.1.2.0/24'
var routeTableName = 'BasicNVA'
var NvmPrivateIPAddress = '10.1.1.4'
var nsgname = 'DefaultNSG'
var scaleNumber = 3

resource uniqueDnsPrefixForVM_resource 'Microsoft.Network/publicIPAddresses@2020-08-01' = [
  for i in range(0, scaleNumber): {
    name: concat(uniqueDnsPrefixForVM, i)
    location: location
    properties: {
      publicIPAllocationMethod: publicIPAddressType
      dnsSettings: {
        domainNameLabel: concat(uniqueDnsPrefixForVM, i)
      }
    }
  }
]

resource DefaultNSG 'Microsoft.Network/networkSecurityGroups@2015-06-15' = {
  name: 'DefaultNSG'
  location: location
  properties: {
    securityRules: [
      {
        name: 'rdp_rule'
        properties: {
          description: 'Allow RDP'
          protocol: 'Tcp'
          sourcePortRange: '*'
          destinationPortRange: '3389'
          sourceAddressPrefix: 'Internet'
          destinationAddressPrefix: '*'
          access: 'Allow'
          priority: 100
          direction: 'Inbound'
        }
      }
    ]
  }
}

resource routeTable 'Microsoft.Network/routeTables@2015-06-15' = {
  name: routeTableName
  location: location
  properties: {
    routes: [
      {
        name: 'VirtualApplianceRouteToSubnet3'
        properties: {
          addressPrefix: Subnet3Prefix
          nextHopType: 'VirtualAppliance'
          nextHopIpAddress: NvmPrivateIPAddress
        }
      }
    ]
  }
}

resource VNet 'Microsoft.Network/virtualNetworks@2015-06-15' = {
  name: VNetName
  location: location
  properties: {
    addressSpace: {
      addressPrefixes: [
        VNetAddressPrefix
      ]
    }
    subnets: [
      {
        name: Subnet1Name
        properties: {
          addressPrefix: Subnet1Prefix
          networkSecurityGroup: {
            id: resourceId('Microsoft.Network/networkSecurityGroups', nsgname)
          }
          routeTable: {
            id: routeTable.id
          }
        }
      }
      {
        name: Subnet2Name
        properties: {
          addressPrefix: Subnet2Prefix
          networkSecurityGroup: {
            id: resourceId('Microsoft.Network/networkSecurityGroups', nsgname)
          }
        }
      }
      {
        name: Subnet3Name
        properties: {
          addressPrefix: Subnet3Prefix
          networkSecurityGroup: {
            id: resourceId('Microsoft.Network/networkSecurityGroups', nsgname)
          }
        }
      }
    ]
  }
  dependsOn: [
    DefaultNSG
  ]
}

resource Nic0 'Microsoft.Network/networkInterfaces@2015-06-15' = {
  name: 'Nic0'
  location: location
  properties: {
    ipConfigurations: [
      {
        name: 'ipconfig1'
        properties: {
          privateIPAllocationMethod: 'Dynamic'
          publicIPAddress: {
            id: resourceId('Microsoft.Network/publicIPAddresses', '${uniqueDnsPrefixForVM}0')
          }
          subnet: {
            id: resourceId('Microsoft.Network/virtualNetworks/subnets', VNetName, Subnet1Name)
          }
        }
      }
    ]
  }
  dependsOn: [
    VNet
    uniqueDnsPrefixForVM_resource[0]
  ]
}

resource Nic1 'Microsoft.Network/networkInterfaces@2015-06-15' = {
  name: 'Nic1'
  location: location
  properties: {
    ipConfigurations: [
      {
        name: 'ipconfig1'
        properties: {
          privateIPAllocationMethod: 'Static'
          privateIPAddress: NvmPrivateIPAddress
          publicIPAddress: {
            id: resourceId('Microsoft.Network/publicIPAddresses', '${uniqueDnsPrefixForVM}1')
          }
          subnet: {
            id: resourceId('Microsoft.Network/virtualNetworks/subnets', VNetName, Subnet2Name)
          }
        }
      }
    ]
    enableIPForwarding: true
  }
  dependsOn: [
    uniqueDnsPrefixForVM_resource[1]
    VNet
  ]
}

resource Nic2 'Microsoft.Network/networkInterfaces@2015-06-15' = {
  name: 'Nic2'
  location: location
  properties: {
    ipConfigurations: [
      {
        name: 'ipconfig1'
        properties: {
          privateIPAllocationMethod: 'Dynamic'
          publicIPAddress: {
            id: resourceId('Microsoft.Network/publicIPAddresses', '${uniqueDnsPrefixForVM}2')
          }
          subnet: {
            id: resourceId('Microsoft.Network/virtualNetworks/subnets', VNetName, Subnet3Name)
          }
        }
      }
    ]
  }
  dependsOn: [
    uniqueDnsPrefixForVM_resource[2]
    VNet
  ]
}

resource vmNamePrefix_resource 'Microsoft.Compute/virtualMachines@2016-04-30-preview' = [
  for i in range(0, scaleNumber): {
    name: concat(vmNamePrefix, i)
    location: location
    properties: {
      hardwareProfile: {
        vmSize: vmsize
      }
      osProfile: {
        computerName: concat(vmNamePrefix, i)
        adminUsername: adminUsername
        adminPassword: adminPassword
      }
      storageProfile: {
        imageReference: {
          publisher: imagePublisher
          offer: imageOffer
          sku: windowsOSVersion
          version: 'latest'
        }
        osDisk: {
          createOption: 'FromImage'
        }
      }
      networkProfile: {
        networkInterfaces: [
          {
            id: resourceId('Microsoft.Network/networkInterfaces', 'Nic${i}')
          }
        ]
      }
    }
    dependsOn: [
      Nic0
      Nic1
      Nic2
    ]
  }
]
