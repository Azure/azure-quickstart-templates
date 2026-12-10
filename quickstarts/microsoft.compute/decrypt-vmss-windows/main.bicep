@description('Name of VMSS to be decrypted')
@maxLength(61)
param vmssName string

@description('Type of the volume OS or Data to perform encryption operation')
param volumeType string = 'All'

@description('Default location')
param location string = resourceGroup().location

@description('Pass in an unique value like a GUID everytime the operation needs to be force run')
param forceUpdateTag string = uniqueString(resourceGroup().id, deployment().name)

resource extension 'Microsoft.Compute/virtualMachineScaleSets/extensions@2020-12-01' = {
  name: '${vmssName}/AzureDiskEncryption'
  location: location
  properties: {
    publisher: 'Microsoft.Azure.Security'
    type: 'AzureDiskEncryption'
    typeHandlerVersion: '2.2'
    autoUpgradeMinorVersion: true
    forceUpdateTag: forceUpdateTag
    settings: {
      EncryptionOperation: 'DisableEncryption'
      VolumeType: volumeType
    }
  }
}
