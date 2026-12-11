@description('SQL Server Virtual Machine Name')
param virtualMachineName string = 'vmName'

@description('SQL Server Virtual Machine Size')
@allowed([
  'Standard_D2s_v3'
  'Standard_D2s_v3'
  'Standard_D2s_v3'
  'Standard_D2s_v3'
  'Standard_D4s_v3'
  'Standard_D8s_v3'
  'Standard_D4s_v3'
  'Standard_D4s_v3'
  'Standard_D8s_v3'
  'Standard_D16s_v3'
])
param virtualMachineSize string = 'Standard_D2s_v3'

@description('SQL Server Virtual Machine Administrator User Name')
param adminUsername string

@description('SQL Server Virtual Machine Administrator Password')
@minLength(12)
@secure()
param adminPassword string

@description('Location for all resources.')
param location string = resourceGroup().location

var storageAccountName = '${uniqueString(resourceGroup().id)}storage'
var vmNSGName = 'ExistingNsg'
var ipAddressName = 'ExistingPip'
var virtualNetworkName = 'ExistingVNet'
var vmNicName = 'ExistingNic'

resource storageAccount 'Microsoft.Storage/storageAccounts@2020-08-01-preview' = {
  name: storageAccountName
  location: location
  tags: {
    displayName: 'Storage Account'
  }
  sku: {
    name: 'Standard_LRS'
  }
  kind: 'Storage'
  properties: {}
}

resource vmNSG 'Microsoft.Network/networkSecurityGroups@2016-03-30' = {
  name: vmNSGName
  location: location
  tags: {
    displayName: 'VM NSG'
  }
}

resource ipAddress 'Microsoft.Network/publicIPAddresses@2016-03-30' = {
  name: ipAddressName
  location: location
  tags: {
    displayName: 'VM Public IP'
  }
  properties: {
    publicIPAllocationMethod: 'Static'
    idleTimeoutInMinutes: 4
  }
}

resource virtualNetwork 'Microsoft.Network/virtualNetworks@2016-03-30' = {
  name: virtualNetworkName
  location: location
  tags: {
    displayName: 'Virtual Network'
  }
  properties: {
    addressSpace: {
      addressPrefixes: [
        '10.0.0.0/16'
      ]
    }
    subnets: [
      {
        name: 'default'
        properties: {
          addressPrefix: '10.0.1.0/24'
          networkSecurityGroup: {
            id: vmNSG.id
          }
        }
      }
    ]
  }
}

resource vmNic 'Microsoft.Network/networkInterfaces@2016-03-30' = {
  name: vmNicName
  location: location
  tags: {
    displayName: 'VM NIC'
  }
  properties: {
    ipConfigurations: [
      {
        name: 'ipconfig1'
        properties: {
          privateIPAllocationMethod: 'Dynamic'
          publicIPAddress: {
            id: resourceId('Microsoft.Network/publicIPAddresses', ipAddressName)
          }
          subnet: {
            id: resourceId('Microsoft.Network/virtualNetworks/subnets', virtualNetworkName, 'default')
          }
        }
      }
    ]
  }
  dependsOn: [
    virtualNetwork
  ]
}

resource virtualMachine 'Microsoft.Compute/virtualMachines@2017-03-30' = {
  name: virtualMachineName
  location: location
  tags: {
    displayName: 'Virtual Machine'
  }
  properties: {
    hardwareProfile: {
      vmSize: virtualMachineSize
    }
    osProfile: {
      computerName: 'windowsvm'
      adminUsername: adminUsername
      adminPassword: adminPassword
      windowsConfiguration: {
        provisionVmAgent: 'true'
      }
    }
    storageProfile: {
      imageReference: {
        publisher: 'MicrosoftSQLServer'
        offer: 'SQL2014SP2-WS2012R2'
        sku: 'Enterprise'
        version: 'latest'
      }
      osDisk: {
        name: '${virtualMachineName}_OSDisk'
        caching: 'ReadWrite'
        createOption: 'FromImage'
      }
      dataDisks: [
        {
          name: '${virtualMachineName}_DataDisk1'
          createOption: 'Empty'
          lun: 0
          diskSizeGB: 1023
          caching: 'ReadOnly'
        }
      ]
    }
    networkProfile: {
      networkInterfaces: [
        {
          id: vmNic.id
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

resource virtualMachineName_SqlIaasExtension 'Microsoft.Compute/virtualMachines/extensions@2015-06-15' = {
  parent: virtualMachine
  name: 'SqlIaasExtension'
  location: location
  properties: {
    type: 'SqlIaaSAgent'
    publisher: 'Microsoft.SqlServer.Management'
    typeHandlerVersion: '1.2'
    autoUpgradeMinorVersion: 'true'
    settings: {
      AutoTelemetrySettings: {
        Region: location
      }
      AutoPatchingSettings: {
        PatchCategory: 'WindowsMandatoryUpdates'
        Enable: true
        DayOfWeek: 'Sunday'
        MaintenanceWindowStartingHour: '2'
        MaintenanceWindowDuration: '60'
      }
      KeyVaultCredentialSettings: {
        Enable: false
      }
      ServerConfigurationsManagementSettings: {
        SQLConnectivityUpdateSettings: {
          ConnectivityType: 'Private'
          Port: '1433'
        }
        SQLWorkloadTypeUpdateSettings: {
          SQLWorkloadType: 'GENERAL'
        }
        SQLStorageUpdateSettings: {
          DiskCount: '1'
          NumberOfColumns: '1'
          StartingDeviceID: '2'
          DiskConfigurationType: 'NEW'
        }
        AdditionalFeaturesServerConfigurations: {
          IsRServicesEnabled: 'false'
        }
      }
    }
  }
}
