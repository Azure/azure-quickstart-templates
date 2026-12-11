@description('Name of the VM')
param vmName string

@description('Type of OS on the existing vhd')
@allowed([
  'Linux'
])
param osType string = 'Linux'

@description('URI of the existing VHD in ARM standard or premium storage')
param osDiskVhdUri string

@description('Size of the VM')
param vmSize string = 'Standard_A1_v2'

@description('Diskspace size of the VM')
@allowed([
  '150'
  '300'
])
param vmDiskSizeGB string = '150'

@description('Name of the existing VNET resource group')
param existingVirtualNetworkResourceGroup string = resourceGroup().name

@description('Name of the existing VNET')
param existingVirtualNetworkName string

@description('Name of the subnet in the virtual network you want to use')
param subnetName string

@description('Name of the network Security Group that needs to be assocated to virtual NIC. ')
param existingSecurityGroupName string

@description('Unique DNS Name for the Public IP used to access the Virtual Machine.')
param dnsNameForPublicIP string

@description('Location for all resources.')
param location string = resourceGroup().location

var diagStorageAccountName = '${uniqueString(resourceGroup().id)}specvm'
var publicIPAddressType = 'Dynamic'
var subnetRef = resourceId(
  existingVirtualNetworkResourceGroup,
  'Microsoft.Network/virtualNetworks/subnets',
  existingVirtualNetworkName,
  subnetName
)
var nicName = vmName
var publicIPAddressName = vmName

resource diagStorageAccount 'Microsoft.Storage/storageAccounts@2020-08-01-preview' = {
  name: diagStorageAccountName
  location: location
  sku: {
    name: 'Standard_GRS'
  }
  kind: 'Storage'
  properties: {}
}

resource publicIPAddress 'Microsoft.Network/publicIPAddresses@2015-06-15' = {
  name: publicIPAddressName
  location: location
  tags: {
    displayName: 'PublicIPAddress'
  }
  properties: {
    publicIPAllocationMethod: publicIPAddressType
    dnsSettings: {
      domainNameLabel: dnsNameForPublicIP
    }
  }
}

resource nic 'Microsoft.Network/networkInterfaces@2017-03-01' = {
  name: nicName
  location: location
  tags: {
    displayName: 'NetworkInterface'
  }
  properties: {
    networkSecurityGroup: {
      id: resourceId(
        existingVirtualNetworkResourceGroup,
        'Microsoft.Network/networkSecurityGroups',
        existingSecurityGroupName
      )
    }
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

resource vm 'Microsoft.Compute/virtualMachines@2017-03-30' = {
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
        managedDisk: {
          id: vmName_OSdisk.id
        }
        createOption: 'Attach'
        diskSizeGB: vmDiskSizeGB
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
        storageUri: reference(resourceId('Microsoft.Storage/storageAccounts', diagStorageAccountName), '2020-08-01-preview').primaryEndpoints.blob
      }
    }
  }
}
