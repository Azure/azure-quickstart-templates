@description('Name of VMSS to be decrypted')
@maxLength(61)
param vmssName string

@description('Type of the volume to perform encryption operation (Linux VMSS Preview only supports Data)')
param volumeType string = 'Data'

@description('Default location')
param location string = resourceGroup().location

@description('Pass in an unique value like a GUID everytime the operation needs to be force run')
param forceUpdateTag string = '1.0'

var extensionName = 'AzureDiskEncryptionForLinux'
var extensionVersion = '1.1'
var encryptionOperation = 'DisableEncryption'

resource vmss 'Microsoft.Compute/virtualMachineScaleSets@2020-12-01' = {
  name: vmssName
  location: location
  sku: {
    name: 'Standard_D2_v3'
    tier: 'Standard'
    capacity: 2
  }
  properties: {
    virtualMachineProfile: {
      extensionProfile: {
        extensions: [
          {
            name: extensionName
            properties: {
              publisher: 'Microsoft.Azure.Security'
              type: extensionName
              typeHandlerVersion: extensionVersion
              autoUpgradeMinorVersion: true
              forceUpdateTag: forceUpdateTag
              settings: {
                VolumeType: volumeType
                EncryptionOperation: encryptionOperation
              }
            }
          }
        ]
      }
    }
  }
}
