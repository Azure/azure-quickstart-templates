@description('Name of VMSS to be encrypted.')
@maxLength(61)
param vmssName string

@description('Name of the KeyVault to place the volume encryption key.')
param keyVaultName string

@description('Resource group of the KeyVault')
param keyVaultResourceGroup string

@description('URL of the KeyEncryptionKey used to encrypt the volume encryption key')
param keyEncryptionKeyURL string = ''

@description('keyEncryptionAlgorithm used to wrap volume encryption key using KeyEncryptionKeyURL')
param keyEncryptionAlgorithm string = 'RSA-OAEP'

@description('Volume type being targeted for encryption operation (Data is the only supported type in Linux VMSS Preview)')
param volumeType string = 'Data'

@description('Pass in a unique value like a GUID everytime the operation needs to be force run')
param forceUpdateTag string = '1.0'

@description('Default location')
param location string = resourceGroup().location

var extensionName = 'AzureDiskEncryptionForLinux'
var extensionVersion = '1.1'
var encryptionOperation = 'EnableEncryption'
var keyVaultURL = concat('https://', keyVaultName, environment().suffixes.keyvaultDns)
var keyVaultResourceID = resourceId(keyVaultResourceGroup, 'Microsoft.KeyVault/vaults/', keyVaultName)

resource vmss 'Microsoft.Compute/virtualMachineScaleSets@2021-04-01' = {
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
        ]
      }
    }
  }
}
