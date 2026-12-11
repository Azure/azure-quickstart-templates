@description('Username for the Virtual Machine.')
param adminUsername string

@description('Password for the Virtual Machine.')
@secure()
param adminPassword string

@description('Unique DNS Name for the Public IP used to access the Virtual Machine.')
param dnsLabelPrefix string = concat('vm-', uniqueString(resourceGroup().id))

@description('The Windows version for the VM. This will pick a fully patched image of this given Windows version. Allowed values: 2008-R2-SP1, 2012-Datacenter, 2012-R2-Datacenter.')
@allowed([
  '2008-R2-SP1'
  '2008-R2-SP1-smalldisk'
  '2008-R2-SP1-zhcn'
  '2012-Datacenter'
  '2012-datacenter-gensecond'
  '2012-Datacenter-smalldisk'
  '2012-Datacenter-zhcn'
  '2012-R2-Datacenter'
  '2012-r2-datacenter-gensecond'
  '2012-R2-Datacenter-smalldisk'
  '2012-R2-Datacenter-zhcn'
  '2016-Datacenter'
  '2016-datacenter-gensecond'
  '2016-Datacenter-Server-Core'
  '2016-Datacenter-Server-Core-smalldisk'
  '2016-Datacenter-smalldisk'
  '2016-Datacenter-with-Containers'
  '2016-Datacenter-with-RDSH'
  '2016-Datacenter-zhcn'
  '2019-Datacenter'
  '2019-Datacenter-Core'
  '2019-Datacenter-Core-smalldisk'
  '2019-Datacenter-Core-with-Containers'
  '2019-Datacenter-Core-with-Containers-smalldisk'
  '2019-datacenter-gensecond'
  '2019-Datacenter-smalldisk'
  '2019-Datacenter-with-Containers'
  '2019-Datacenter-with-Containers-smalldisk'
  '2019-Datacenter-zhcn'
])
param windowsOSVersion string = '2019-Datacenter'

@description('VM Size, note the VM Size determnines the max number of disks available, use \'az vm list-sizes\' or \'Get-AzVmSize\' for details.')
param vmSize string = 'Standard_D2_v3'

@description('The number of VMs to create.')
@minValue(1)
@maxValue(10)
param numberOfVms int = 2

@description('This parameter allows the user to select the number of disks they want')
@minValue(1)
@maxValue(64)
param numDataDisks int = 4

@description('Size of the data disks')
@minValue(16)
@maxValue(4096)
param sizeOfDataDisksInGB int = 100

@description('Location for all resources.')
param location string = resourceGroup().location

var storageAccountName = 'diags${uniqueString(resourceGroup().id)}'
var nicName = 'dynamicDisksVMNic'
var addressPrefix = '10.0.0.0/16'
var subnetName = 'Subnet'
var subnetPrefix = '10.0.0.0/24'
var publicIPAddressName = 'dynamicDisksPublicIP'
var vmName = 'dynamicDisksVM'
var virtualNetworkName = 'dynamicDisksVNET'
var subnetRef = resourceId('Microsoft.Network/virtualNetworks/subnets', virtualNetworkName, subnetName)

resource storageAccount 'Microsoft.Storage/storageAccounts@2019-04-01' = {
  name: storageAccountName
  location: location
  sku: {
    name: 'Standard_LRS'
  }
  kind: 'Storage'
  properties: {}
}

resource publicIPAddress 'Microsoft.Network/publicIPAddresses@2019-06-01' = [
  for i in range(0, numberOfVms): {
    name: concat(publicIPAddressName, i)
    location: location
    properties: {
      publicIPAllocationMethod: 'Dynamic'
      dnsSettings: {
        domainNameLabel: concat(dnsLabelPrefix, i)
      }
    }
  }
]

resource virtualNetwork 'Microsoft.Network/virtualNetworks@2019-06-01' = {
  name: virtualNetworkName
  location: location
  properties: {
    addressSpace: {
      addressPrefixes: [
        addressPrefix
      ]
    }
    subnets: [
      {
        name: subnetName
        properties: {
          addressPrefix: subnetPrefix
        }
      }
    ]
  }
}

resource nic 'Microsoft.Network/networkInterfaces@2019-06-01' = [
  for i in range(0, numberOfVms): {
    name: concat(nicName, i)
    location: location
    properties: {
      ipConfigurations: [
        {
          name: 'ipconfig1'
          properties: {
            privateIPAllocationMethod: 'Dynamic'
            publicIPAddress: {
              id: resourceId('Microsoft.Network/publicIPAddresses', concat(publicIPAddressName, i))
            }
            subnet: {
              id: subnetRef
            }
          }
        }
      ]
    }
    dependsOn: [
      publicIPAddress
      virtualNetwork
    ]
  }
]

resource vm 'Microsoft.Compute/virtualMachines@2019-03-01' = [
  for i in range(0, numberOfVms): {
    name: concat(vmName, i)
    location: location
    properties: {
      hardwareProfile: {
        vmSize: vmSize
      }
      osProfile: {
        computerName: concat(vmName, i)
        adminUsername: adminUsername
        adminPassword: adminPassword
      }
      storageProfile: {
        imageReference: {
          publisher: 'MicrosoftWindowsServer'
          offer: 'WindowsServer'
          sku: windowsOSVersion
          version: 'latest'
        }
        osDisk: {
          name: '${vmName}${i}_OSDisk'
          caching: 'ReadWrite'
          createOption: 'FromImage'
        }
        dataDisks: [
          for j in range(0, numDataDisks): {
            caching: 'ReadWrite'
            diskSizeGB: sizeOfDataDisksInGB
            lun: j
            name: '${vmName}-datadisk${i}${j}'
            createOption: 'Empty'
          }
        ]
      }
      networkProfile: {
        networkInterfaces: [
          {
            id: resourceId('Microsoft.Network/networkInterfaces', concat(nicName, i))
          }
        ]
      }
      diagnosticsProfile: {
        bootDiagnostics: {
          enabled: true
          storageUri: reference(storageAccountName).primaryEndpoints.blob
        }
      }
    }
    dependsOn: [
      storageAccount
      nic
    ]
  }
]
