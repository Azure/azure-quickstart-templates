@description('Existing SQL Server virtual machine name.')
param existingVirtualMachineName string

@description('SQL Server Auto Patching Day of A Week')
@allowed([
  'Everyday'
  'Never'
  'Sunday'
  'Monday'
  'Tuesday'
  'Wednesday'
  'Thursday'
  'Friday'
  'Saturday'
])
param sqlAutopatchingDayOfWeek string = 'Sunday'

@description('SQL Server Auto Patching Starting Hour')
@allowed([
  '0'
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
])
param sqlAutopatchingStartHour string = '2'

@description('SQL Server Auto Patching Duration Window in minutes')
@allowed([
  '30'
  '60'
  '90'
  '120'
  '150'
  '180'
])
param sqlAutopatchingWindowDuration string = '60'

@description('Location for all resources.')
param location string = resourceGroup().location

resource extension 'Microsoft.Compute/virtualMachines/extensions@2020-12-01' = {
  name: '${existingVirtualMachineName}/SqlIaasExtension'
  location: location
  properties: {
    type: 'SqlIaaSAgent'
    publisher: 'Microsoft.SqlServer.Management'
    typeHandlerVersion: '1.2'
    autoUpgradeMinorVersion: 'true'
    settings: {
      AutoPatchingSettings: {
        PatchCategory: 'WindowsMandatoryUpdates'
        Enable: true
        DayOfWeek: sqlAutopatchingDayOfWeek
        MaintenanceWindowStartingHour: sqlAutopatchingStartHour
        MaintenanceWindowDuration: sqlAutopatchingWindowDuration
      }
    }
  }
}
