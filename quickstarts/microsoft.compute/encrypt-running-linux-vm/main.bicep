@description('Name of the virtual machine')
param vmName string

@description('Name of the KeyVault to place the volume encryption key.')
param keyVaultName string

@description('Resource group of the KeyVault')
param keyVaultResourceGroup string

@description('URL of the KeyEncryptionKey used to encrypt the volume encryption key')
param keyEncryptionKeyURL string = ''

@description('keyEncryptionAlgorithm used to wrap volume encryption key using KeyEncryptionKeyURL')
param keyEncryptionAlgorithm string = 'RSA-OAEP'

@description('Default location')
param location string = resourceGroup().location

@description('Volume type being targeted for encryption operatio')
param volumeType string = 'Data'

@description('Pass in a unique value like a GUID everytime the operation needs to be force run')
param forceUpdateTag string = '1.0'

var extensionName = 'AzureDiskEncryptionForLinux'
var extensionVersion = '1.1'
var encryptionOperation = 'EnableEncryption'
var keyVaultURL = 'https://${keyVaultName}'
var keyVaultResourceID = '${subscription().id}/resourceGroups/${keyVaultResourceGroup}/providers/Microsoft.KeyVault/vaults/${keyVaultName}'

resource extension 'Microsoft.Compute/virtualMachines/extensions@2020-12-01' = {
  location: location
  name: '${vmName}/diskEncryption'
  properties: {
    publisher: 'Microsoft.Azure.Security'
    type: extensionName
    typeHandlerVersion: extensionVersion
    autoUpgradeMinorVersion: true
    forceUpdateTag: forceUpdateTag
    settings: {
      EncryptionOperation: encryptionOperation
      KeyVaultURL: keyVaultURL
      KeyVaultResourceId: keyVaultResourceID
      KeyEncryptionKeyURL: keyEncryptionKeyURL
      KekVaultResourceId: (empty(keyEncryptionKeyURL) ? '' : keyVaultResourceID)
      KeyEncryptionAlgorithm: keyEncryptionAlgorithm
      VolumeType: volumeType
    }
  }
}
