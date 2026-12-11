param MSIName string
param location string

resource MSI 'Microsoft.ManagedIdentity/userAssignedIdentities@2023-01-31' = {
  name: MSIName
  location: location
  properties: {}
}
