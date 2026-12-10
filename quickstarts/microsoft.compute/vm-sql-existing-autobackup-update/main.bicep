@description('Existing SQL Server virtual machine name')
param existingVirtualMachineName string

@description('SQL Server Auto Backup Retention Period')
@allowed([
  '1'
  '2'
  '3'
  '4'
  '5'
  '6'
  '7'
  '8'
  '9'
  '10'
  '11'
  '12'
  '13'
  '14'
  '15'
  '16'
  '17'
  '18'
  '19'
  '20'
  '21'
  '22'
  '23'
  '24'
  '25'
  '26'
  '27'
  '28'
  '29'
  '30'
])
param sqlAutobackupRetentionPeriod string = '2'

@description('SQL Server Auto Backup Storage Account Name')
param sqlAutobackupStorageAccountName string

@description('SQL Server Auto Backup Encryption Password')
@secure()
param sqlAutobackupEncryptionPassword string

@description('Location for all resources.')
param location string = resourceGroup().location

resource existingVirtualMachineName_SqlIaasExtension 'Microsoft.Compute/virtualMachines/extensions@2021-07-01' = {
  name: '${existingVirtualMachineName}/SqlIaasExtension'
  location: location
  properties: {
    type: 'SqlIaaSAgent'
    publisher: 'Microsoft.SqlServer.Management'
    typeHandlerVersion: '1.2'
    autoUpgradeMinorVersion: true
    settings: {
      AutoBackupSettings: {
        Enable: true
        RetentionPeriod: sqlAutobackupRetentionPeriod
        EnableEncryption: true
      }
    }
    protectedSettings: {
      StorageUrl: reference(
        resourceId('Microsoft.Storage/storageAccounts', sqlAutobackupStorageAccountName),
        '2021-04-01'
      ).primaryEndpoints.blob
      StorageAccessKey: listKeys(
        resourceId('Microsoft.Storage/storageAccounts', sqlAutobackupStorageAccountName),
        '2021-04-01'
      ).keys[0].value
      Password: sqlAutobackupEncryptionPassword
    }
  }
}
