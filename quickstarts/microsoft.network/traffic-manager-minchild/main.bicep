@description('Name of the parent profile for the nested traffic manager endpoints')
param TMProfileParent string

@description('Name of the existing Traffic Manager endpoint profile 1')
param existingTMProfileName1 string

@description('Name of the existing Traffic Manager DNS name 1')
param TMProfileDNS1 string

@description('Name of the existing Traffic Manager endpoint profile 2')
param existingTMProfileName2 string

@description('Name of the existing Traffic Manager DNS name 2')
param TMProfileDNS2 string

var targetid1 = resourceId('Microsoft.Network/trafficManagerProfiles', existingTMProfileName1)
var targetid2 = resourceId('Microsoft.Network/trafficManagerProfiles', existingTMProfileName2)

resource trafficManagerProfiles 'Microsoft.Network/trafficManagerProfiles@2018-08-01' = {
  name: TMProfileParent
  location: 'global'
  properties: {
    profileStatus: 'Enabled'
    trafficRoutingMethod: 'Priority'
    dnsConfig: {
      relativeName: TMProfileParent
      ttl: 90
    }
    monitorConfig: {
      profileMonitorStatus: 'Enabled'
      protocol: 'HTTP'
      port: 80
      path: '/'
      intervalInSeconds: 30
      toleratedNumberOfFailures: 3
      timeoutInSeconds: 10
    }
    endpoints: [
      {
        name: 'multivalue'
        type: 'Microsoft.Network/trafficManagerProfiles/nestedEndpoints'
        properties: {
          endpointStatus: 'Enabled'
          endpointMonitorStatus: 'Online'
          targetResourceId: targetid1
          target: TMProfileDNS1
          weight: 100
          priority: 1
          minChildEndpoints: 1
          minChildEndpointsIPv4: 3
          minChildEndpointsIPv6: 2
        }
      }
      {
        name: 'weighted'
        type: 'Microsoft.Network/trafficManagerProfiles/nestedEndpoints'
        properties: {
          endpointStatus: 'Enabled'
          endpointMonitorStatus: 'Online'
          targetResourceId: targetid2
          target: TMProfileDNS2
          weight: 1
          priority: 2
          minChildEndpoints: 1
        }
      }
    ]
    trafficViewEnrollmentStatus: 'Disabled'
    maxReturn: 0
  }
}
