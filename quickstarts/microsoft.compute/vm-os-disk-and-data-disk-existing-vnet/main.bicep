@description('Name of the VM')
param vmName string

@description('Type of OS on the existing vhd')
@allowed([
  'Windows'
  'Linux'
])
param osType string

@description('Uri of the existing OS VHD in ARM standard or premium storage')
param osDiskVhdUri string

@description('Uri of the existing data disk VHD in ARM standard or premium storage')
param dataDisk0VhdUri string

@description('Size of the VM')
param vmSize string

@description('Name of the existing VNET')
param existingVirtualNetworkName string

@description('Name of the existing VNET resource group')
param existingVirtualNetworkResourceGroup string = resourceGroup().name

@description('Name of the subnet in the virtual network you want to use')
param subnetName string

@description('Location for all resources.')
param location string = resourceGroup().location

var diagStorageAccountName = '${vmName}diag'
var publicIPAddressType = 'Dynamic'
var subnetRef = resourceId(
  existingVirtualNetworkResourceGroup,
  'Microsoft.Network/virtualNetworks/subnets',
  existingVirtualNetworkName,
  subnetName
)
var nicName = '${vmName}-nic1'
var publicIPAddressName = '${vmName}-pip'

resource diagStorageAccount 'Microsoft.Storage/storageAccounts@2021-01-01' = {
  name: diagStorageAccountName
  location: location
  sku: {
    name: 'Standard_GRS'
  }
  kind: 'StorageV2'
  properties: {}
}

resource publicIPAddress 'Microsoft.Network/publicIPAddresses@2020-11-01' = {
  name: publicIPAddressName
  location: location
  tags: {
    displayName: 'PublicIPAddress'
  }
  properties: {
    publicIPAllocationMethod: publicIPAddressType
  }
}

resource nic 'Microsoft.Network/networkInterfaces@2020-11-01' = {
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

resource vmName_OSdisk 'Microsoft.Compute/disks@2017-03-30' = {
  name: '${vmName}_OSdisk'
  location: location
  properties: {
    creationData: {
      createOption: 'Import'
      sourceUri: osDiskVhdUri
    }
    osType: osType
  }
}

resource vmName_Datadisk 'Microsoft.Compute/disks@2017-03-30' = {
  name: '${vmName}_Datadisk'
  location: location
  properties: {
    creationData: {
      createOption: 'Import'
      sourceUri: dataDisk0VhdUri
    }
  }
}

resource vm 'Microsoft.Compute/virtualMachines@2020-12-01' = {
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
        caching: 'ReadWrite'
        createOption: 'Attach'
        managedDisk: {
          id: vmName_OSdisk.id
        }
      }
      dataDisks: [
        {
          lun: 0
          managedDisk: {
            id: vmName_Datadisk.id
          }
          caching: 'ReadOnly'
          createOption: 'Attach'
        }
      ]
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
        storageUri: reference(diagStorageAccountName, '2021-02-01').primaryEndpoints.blob
      }
    }
  }
}
