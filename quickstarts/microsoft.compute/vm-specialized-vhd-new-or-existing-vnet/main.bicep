@description('Name of the VM')
param vmName string = 'newvm'

@description('Type of OS on the existing vhd')
@allowed([
  'Windows'
  'Linux'
])
param osType string = 'Windows'

@description('Uri of the existing VHD in ARM standard or premium storage')
param osDiskVhdUri string

@description('Size of the VM')
param vmSize string = 'Standard_D2s_v3'

@description('Specify whether to create a new or existing virtual network for the VM.')
@allowed([
  'new'
  'existing'
])
param vNetNewOrExisting string = 'new'

@description('Name of the existing VNET')
param virtualNetworkName string = 'newVnet'

@description('Name of the existing VNET resource group')
param virtualNetworkResourceGroup string = resourceGroup().name

@description('Name of the subnet in the virtual network you want to use')
param subnetName string = 'subnet-1'

@description('Unique DNS Name for the Public IP used to access the Virtual Machine.')
param dnsNameForPublicIP string = concat('vm-', uniqueString(resourceGroup().id))

@description('Location for all resources.')
param location string = resourceGroup().location

var diagStorageAccountName = '${uniqueString(resourceGroup().id)}specvm'
var subnetRef = resourceId(
  virtualNetworkResourceGroup,
  'Microsoft.Network/virtualNetworks/subnets',
  virtualNetworkName,
  subnetName
)
var nicName = 'nic'
var publicIPAddressName = 'publicIp'
var diskName = '${vmName}-disk'

resource virtualNetwork 'Microsoft.Network/virtualNetworks@2020-08-01' = if (vNetNewOrExisting == 'new') {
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
          addressPrefix: '10.0.0.0/24'
        }
      }
    ]
  }
}

resource diagStorageAccount 'Microsoft.Storage/storageAccounts@2018-07-01' = {
  name: diagStorageAccountName
  location: location
  sku: {
    name: 'Standard_LRS'
  }
  kind: 'Storage'
  properties: {}
}

resource publicIPAddress 'Microsoft.Network/publicIPAddresses@2018-10-01' = {
  name: publicIPAddressName
  location: location
  tags: {
    displayName: 'PublicIPAddress'
  }
  properties: {
    publicIPAllocationMethod: 'Dynamic'
    dnsSettings: {
      domainNameLabel: dnsNameForPublicIP
    }
  }
}

resource nic 'Microsoft.Network/networkInterfaces@2018-10-01' = {
  name: nicName
  location: location
  tags: {
    displayName: 'NetworkInterface'
  }
  properties: {
    ipConfigurations: [
      {
        name: 'ipconfig1'
        properties: {
          privateIPAllocationMethod: 'Dynamic'
          publicIPAddress: {
            id: publicIPAddress.id
          }
          subnet: {
            id: subnetRef
          }
        }
      }
    ]
  }
}

resource disk 'Microsoft.Compute/disks@2018-09-30' = {
  name: diskName
  location: location
  properties: {
    creationData: {
      createOption: 'Import'
      sourceUri: osDiskVhdUri
    }
    osType: osType
  }
}

resource vm 'Microsoft.Compute/virtualMachines@2018-10-01' = {
  name: vmName
  location: location
  tags: {
    displayName: 'VirtualMachine'
  }
  properties: {
    hardwareProfile: {
      vmSize: vmSize
    }
    storageProfile: {
      osDisk: {
        osType: osType
        createOption: 'Attach'
        managedDisk: {
          id: disk.id
        }
      }
    }
    networkProfile: {
      networkInterfaces: [
        {
          id: nic.id
        }
      ]
    }
    diagnosticsProfile: {
      bootDiagnostics: {
        enabled: true
        storageUri: reference(diagStorageAccountName).primaryEndpoints.blob
      }
    }
  }
}
