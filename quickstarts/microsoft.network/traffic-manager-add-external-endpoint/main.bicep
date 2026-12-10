@description('Name of the traffic manager profile to add a endpoint to')
param existingTMProfileName string

@description('Name of the endpoint to add to traffic manager profile')
param endpointName string

var endpointStatus = 'Enabled'
var endpointMonitorStatus = 'Degraded'
var endpointLocation = 'westus'
var target = 'www.msn.com'
var weight = '3'
var priority = '3'

resource externalEndpoint 'Microsoft.Network/TrafficManagerProfiles/ExternalEndpoints@2018-04-01' = {
  name: concat(existingTMProfileName, '/', endpointName)
  properties: {
    endpointStatus: endpointStatus
    endpointLocation: endpointLocation
    endpointMonitorStatus: endpointMonitorStatus
    target: target
    weight: weight
    priority: priority
  }
}
