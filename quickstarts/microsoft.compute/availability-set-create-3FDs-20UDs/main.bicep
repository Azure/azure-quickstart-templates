@description('Location for all resources.')
param location string = resourceGroup().location

resource availabilitySet 'Microsoft.Compute/availabilitySets@2020-06-01' = {
  name: 'availabilitySet1'
  location: location
  properties: {
    platformFaultDomainCount: 3
    platformUpdateDomainCount: 20
  }
}
