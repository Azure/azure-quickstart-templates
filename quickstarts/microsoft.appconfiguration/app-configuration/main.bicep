@description('Specify the locations for all resources.')
param location string = resourceGroup().location

@description('Specify the virtual machine admin user name.')
param adminUsername string

@description('Specify the virtual machine admin password.')
@secure()
param adminPassword string

@description('Specify the DNS label for the virtual machine public IP address. It must be lowercase. It should match the following regular expression, or it will raise an error: ^[a-z][a-z0-9-]{1,61}[a-z0-9]$.')
param domainNameLabel string

@description('Specify the size of the VM.')
param vmSize string = 'Standard_D2_v3'

@description('Specify the storage account name.')
param storageAccountName string

@description('App configuration store name.')
param configStoreName string = format('appconfig{0}', uniqueString(resourceGroup().id))

var nicName = 'myVMNic'
var addressPrefix = '10.0.0.0/16'
var subnetName = 'Subnet'
var subnetPrefix = '10.0.0.0/24'
var publicIPAddressName = 'myPublicIP'
var vmName = 'SimpleWinVM'
var virtualNetworkName = 'MyVNET'
var subnetRef = resourceId('Microsoft.Network/virtualNetworks/subnets', virtualNetworkName, subnetName)
var windowsOSVersionParameters = {
  key: 'version'
  label: 'template'
  value: '2012-R2-Datacenter'
}
var diskSizeGBParameters = {
  key: 'size'
  label: 'template'
  value: '128'
}

resource configStore 'Microsoft.AppConfiguration/configurationStores@2024-05-01' = {
  name: configStoreName
  location: location
  sku: {
    name: 'standard'
  }
}

resource windowsVersionSetting 'Microsoft.AppConfiguration/configurationStores/keyValues@2024-05-01' = {
  parent: configStore
  name: '${string(windowsOSVersionParameters.key)}$${string(windowsOSVersionParameters.label)}'
  properties: {
    value: string(windowsOSVersionParameters.value)
  }
}

resource diskSizeSetting 'Microsoft.AppConfiguration/configurationStores/keyValues@2024-05-01' = {
  parent: configStore
  name: '${string(diskSizeGBParameters.key)}$${string(diskSizeGBParameters.label)}'
  properties: {
    value: string(diskSizeGBParameters.value)
  }
}

resource storageAccount 'Microsoft.Storage/storageAccounts@2023-01-01' = {
  name: storageAccountName
  location: location
  sku: {
    name: 'Standard_LRS'
  }
  kind: 'Storage'
  properties: {}
}

resource publicIPAddress 'Microsoft.Network/publicIPAddresses@2023-11-01' = {
  name: publicIPAddressName
  location: location
  properties: {
    publicIPAllocationMethod: 'Dynamic'
    dnsSettings: {
      domainNameLabel: domainNameLabel
    }
  }
}

resource virtualNetwork 'Microsoft.Network/virtualNetworks@2023-11-01' = {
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

resource nic 'Microsoft.Network/networkInterfaces@2023-11-01' = {
  name: nicName
  location: location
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
  dependsOn: [
    virtualNetwork
  ]
}

resource vm 'Microsoft.Compute/virtualMachines@2024-03-01' = {
  name: vmName
  location: location
  properties: {
    hardwareProfile: {
      vmSize: vmSize
    }
    osProfile: {
      computerName: vmName
      adminUsername: adminUsername
      adminPassword: adminPassword
    }
    storageProfile: {
      imageReference: {
        publisher: 'MicrosoftWindowsServer'
        offer: 'WindowsServer'
        sku: reference(
          resourceId(
            'Microsoft.AppConfiguration/configurationStores/keyValues',
            configStoreName,
            '${windowsOSVersionParameters.key}$${windowsOSVersionParameters.label}'
          ),
          '2024-05-01'
        ).value
        version: 'latest'
      }
      osDisk: {
        createOption: 'FromImage'
      }
      dataDisks: [
        {
          diskSizeGB: reference(
            resourceId(
              'Microsoft.AppConfiguration/configurationStores/keyValues',
              configStoreName,
              '${diskSizeGBParameters.key}$${diskSizeGBParameters.label}'
            ),
            '2024-05-01'
          ).value
          lun: 0
          createOption: 'Empty'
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
        storageUri: storageAccount.properties.primaryEndpoints.blob
      }
    }
  }
}

output hostname string = reference(publicIPAddressName).dnsSettings.fqdn
