@description('Specifies a project name that is used for generating resource names.')
param projectName string

@description('Specifies the location for all of the resources created by this template.')
param location string = resourceGroup().location

@description('Specifies the virtual machine administrator username.')
param adminUsername string

@description('Specifies the virtual machine administrator password.')
@secure()
param adminPassword string

@description('Size of the virtual machines')
param vmSize string = 'Standard_B1s'

var lbName = '${projectName}-lb'
var lbSkuName = 'Standard'
var lbPublicIpAddressName = '${projectName}-lbPublicIP'
var lbPublicIPAddressNameOutbound_var = '${projectName}-lbPublicIPOutbound'
var lbFrontEndName = 'LoadBalancerFrontEnd'
var lbFrontEndNameOutbound = 'LoadBalancerFrontEndOutbound'
var lbBackendPoolName = 'LoadBalancerBackEndPool'
var lbProbeName = 'loadBalancerHealthProbe'
var nsgName = '${projectName}-nsg'
var vNetName = '${projectName}-vnet'
var vNetAddressPrefix = '10.0.0.0/16'
var vNetSubnetName = 'BackendSubnet'
var vNetSubnetAddressPrefix = '10.0.0.0/24'
var bastionName = '${projectName}-bastion'
var bastionSubnetName = 'AzureBastionSubnet'
var vNetBastionSubnetAddressPrefix = '10.0.1.0/24'
var bastionPublicIPAddressName = '${projectName}-bastionPublicIP'
var vmStorageAccountType = 'Premium_LRS'
var nicIpAddresses = [
  '10.0.0.4'
  '10.0.0.5'
  '10.0.0.6'
]

resource aNetworkInterfaces 'Microsoft.Network/networkInterfaces@2020-06-01' = [
  for i in range(0, 3): {
    name: '${projectName}-vm${(i+1)}-networkInterface'
    location: location
    properties: {
      ipConfigurations: [
        {
          name: 'ipconfig1'
          properties: {
            privateIPAllocationMethod: 'Static'
            privateIpAddress: nicIpAddresses[i]
            subnet: {
              id: eBackendSubnet.id
            }
          }
        }
      ]
      networkSecurityGroup: {
        id: lNetworkSecurityGroup.id
      }
    }
    dependsOn: [
      mVirtualNetwork
      eBackendSubnet
      lNetworkSecurityGroup
    ]
  }
]

resource bVmExtensions 'Microsoft.Compute/virtualMachines/extensions@2020-06-01' = [
  for i in range(0, 3): {
    name: '${projectName}-vm${(i+1)}/InstallWebServer'
    location: location
    properties: {
      publisher: 'Microsoft.Compute'
      type: 'CustomScriptExtension'
      typeHandlerVersion: '1.7'
      autoUpgradeMinorVersion: true
      settings: {
        commandToExecute: 'powershell.exe Install-WindowsFeature -name Web-Server -IncludeManagementTools && powershell.exe remove-item \'C:\\inetpub\\wwwroot\\iisstart.htm\' && powershell.exe Add-Content -Path \'C:\\inetpub\\wwwroot\\iisstart.htm\' -Value $(\'Hello World from \' + $env:computername)'
      }
    }
    dependsOn: [
      cVirtualMachines
    ]
  }
]

resource cVirtualMachines 'Microsoft.Compute/virtualMachines@2020-06-01' = [
  for i in range(0, 3): {
    name: '${projectName}-vm${(i+1)}'
    location: location
    properties: {
      hardwareProfile: {
        vmSize: vmSize
      }
      storageProfile: {
        imageReference: {
          publisher: 'MicrosoftWindowsServer'
          offer: 'WindowsServer'
          sku: '2019-Datacenter'
          version: 'latest'
        }
        osDisk: {
          createOption: 'fromImage'
          managedDisk: {
            storageAccountType: vmStorageAccountType
          }
        }
      }
      networkProfile: {
        networkInterfaces: [
          {
            id: resourceId('Microsoft.Network/networkInterfaces', '${projectName}-vm${(i+1)}-networkInterface')
          }
        ]
      }
      osProfile: {
        computerName: '${projectName}-vm${(i+1)}'
        adminUsername: adminUsername
        adminPassword: adminPassword
        windowsConfiguration: {
          enableAutomaticUpdates: true
          provisionVmAgent: true
        }
      }
    }
    dependsOn: [
      aNetworkInterfaces
    ]
  }
]

resource dBastionSubnet 'Microsoft.Network/virtualNetworks/subnets@2020-06-01' = {
  parent: mVirtualNetwork
  name: '${bastionSubnetName}'
  location: location
  properties: {
    addressPrefix: vNetBastionSubnetAddressPrefix
  }
  dependsOn: [
    eBackendSubnet
  ]
}

resource eBackendSubnet 'Microsoft.Network/virtualNetworks/subnets@2020-06-01' = {
  parent: mVirtualNetwork
  name: '${vNetSubnetName}'
  location: location
  properties: {
    addressPrefix: vNetSubnetAddressPrefix
  }
}

resource fBastionHost 'Microsoft.Network/bastionHosts@2020-05-01' = {
  name: bastionName
  location: location
  properties: {
    ipConfigurations: [
      {
        name: 'IpConf'
        properties: {
          privateIPAllocationMethod: 'Dynamic'
          publicIPAddress: {
            id: gBastionPublicIp.id
          }
          subnet: {
            id: dBastionSubnet.id
          }
        }
      }
    ]
  }
  dependsOn: [
    mVirtualNetwork
  ]
}

resource gBastionPublicIp 'Microsoft.Network/publicIPAddresses@2020-06-01' = {
  name: bastionPublicIPAddressName
  location: location
  sku: {
    name: lbSkuName
  }
  properties: {
    publicIPAddressVersion: 'IPv4'
    publicIPAllocationMethod: 'Static'
  }
}

resource hLoadBalancer 'Microsoft.Network/loadBalancers@2020-06-01' = {
  name: lbName
  location: location
  sku: {
    name: lbSkuName
  }
  properties: {
    frontendIPConfigurations: [
      {
        name: lbFrontEndName
        properties: {
          publicIPAddress: {
            id: iLoadBalancerPublicIp.id
          }
        }
      }
      {
        name: lbFrontEndNameOutbound
        properties: {
          publicIPAddress: {
            id: kLoadBalancerOutboundPublicIp.id
          }
        }
      }
    ]
    backendAddressPools: [
      {
        name: lbBackendPoolName
      }
    ]
    loadBalancingRules: [
      {
        name: 'myHTTPRule'
        properties: {
          frontendIPConfiguration: {
            id: resourceId('Microsoft.Network/loadBalancers/frontendIPConfigurations', lbName, lbFrontEndName)
          }
          backendAddressPool: {
            id: resourceId('Microsoft.Network/loadBalancers/backendAddressPools', lbName, lbBackendPoolName)
          }
          frontendPort: 80
          backendPort: 80
          enableFloatingIP: false
          idleTimeoutInMinutes: 15
          protocol: 'Tcp'
          enableTcpReset: true
          loadDistribution: 'Default'
          disableOutboundSnat: true
          probe: {
            id: resourceId('Microsoft.Network/loadBalancers/probes', lbName, lbProbeName)
          }
        }
      }
    ]
    probes: [
      {
        name: lbProbeName
        properties: {
          protocol: 'Http'
          port: 80
          requestPath: '/'
          intervalInSeconds: 5
          numberOfProbes: 2
        }
      }
    ]
    outboundRules: [
      {
        name: 'myOutboundRule'
        properties: {
          allocatedOutboundPorts: 10000
          protocol: 'All'
          enableTcpReset: false
          idleTimeoutInMinutes: 15
          backendAddressPool: {
            id: resourceId('Microsoft.Network/loadBalancers/backendAddressPools', lbName, lbBackendPoolName)
          }
          frontendIPConfigurations: [
            {
              id: resourceId('Microsoft.Network/loadBalancers/frontendIPConfigurations', lbName, lbFrontEndNameOutbound)
            }
          ]
        }
      }
    ]
  }
}

resource iLoadBalancerPublicIp 'Microsoft.Network/publicIPAddresses@2020-06-01' = {
  name: lbPublicIpAddressName
  location: location
  sku: {
    name: lbSkuName
  }
  properties: {
    publicIPAddressVersion: 'IPv4'
    publicIPAllocationMethod: 'Static'
  }
}

resource jLoadBalancerBackendPool 'Microsoft.Network/loadBalancers/backendAddressPools@2020-05-01' = {
  name: '${lbName}/${lbBackendPoolName}'
  location: location
  properties: {
    loadBalancerBackendAddresses: [
      for (item, j) in nicIpAddresses: {
        name: 'address${j}'
        properties: {
          virtualNetwork: {
            id: resourceId('Microsoft.Network/virtualNetworks', vNetName)
          }
          ipAddress: item
        }
      }
    ]
  }
  dependsOn: [
    hLoadBalancer
  ]
}

resource kLoadBalancerOutboundPublicIp 'Microsoft.Network/publicIPAddresses@2020-06-01' = {
  name: lbPublicIPAddressNameOutbound_var
  location: location
  sku: {
    name: lbSkuName
  }
  properties: {
    publicIPAddressVersion: 'IPv4'
    publicIPAllocationMethod: 'Static'
  }
}

resource lNetworkSecurityGroup 'Microsoft.Network/networkSecurityGroups@2020-06-01' = {
  name: nsgName
  location: location
  properties: {
    securityRules: [
      {
        name: 'AllowHTTPInbound'
        properties: {
          protocol: '*'
          sourcePortRange: '*'
          destinationPortRange: '80'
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

resource mVirtualNetwork 'Microsoft.Network/virtualNetworks@2020-06-01' = {
  name: vNetName
  location: location
  properties: {
    addressSpace: {
      addressPrefixes: [
        vNetAddressPrefix
      ]
    }
  }
}
