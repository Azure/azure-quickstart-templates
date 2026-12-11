@description('The name of the frontdoor resource.')
param frontDoorName string

@description('The hostname of the backend. Must be an IP address or FQDN.')
param backendAddress string

@description('Whether to allow session affinity on this host. Valid options are \'Enabled\' or \'Disabled\'.')
@allowed([
  'Enabled'
  'Disabled'
])
param sessionAffinityEnabledState string

@description('The TTL to use in seconds for session affinity, if applicable.')
param sessionAffinityTtlSeconds int

var frontdoorLocation = 'global'
var frontDoorSuffix = ((toLower(environment().name) == 'azureusgovernment')
  ? 'azurefd.us'
  : environment().suffixes.azureFrontDoorEndpointSuffix)
var frontDoorHostName = concat(toLower(frontDoorName), '.', frontDoorSuffix)

resource frontDoor 'Microsoft.Network/frontDoors@2020-07-01' = {
  name: frontDoorName
  location: frontdoorLocation
  properties: {
    routingRules: [
      {
        name: 'routingRule1'
        properties: {
          frontendEndpoints: [
            {
              id: resourceId('Microsoft.Network/frontDoors/frontendEndpoints', frontDoorName, 'frontendEndpoint1')
            }
          ]
          acceptedProtocols: [
            'Http'
          ]
          patternsToMatch: [
            '/*'
          ]
          routeConfiguration: {
            '@odata.type': '#Microsoft.Azure.FrontDoor.Models.FrontdoorForwardingConfiguration'
            forwardingProtocol: 'MatchRequest'
            backendPool: {
              id: resourceId('Microsoft.Network/frontDoors/backendPools', frontDoorName, 'backendPool1')
            }
          }
          enabledState: 'Enabled'
        }
      }
    ]
    healthProbeSettings: [
      {
        name: 'healthProbeSettings1'
        properties: {
          path: '/'
          protocol: 'Http'
          intervalInSeconds: 120
        }
      }
    ]
    loadBalancingSettings: [
      {
        name: 'loadBalancingSettings1'
        properties: {
          sampleSize: 4
          successfulSamplesRequired: 2
        }
      }
    ]
    backendPools: [
      {
        name: 'backendPool1'
        properties: {
          backends: [
            {
              address: backendAddress
              httpPort: 80
              httpsPort: 443
              weight: 50
              priority: 1
              enabledState: 'Enabled'
            }
          ]
          loadBalancingSettings: {
            id: resourceId(
              'Microsoft.Network/frontDoors/loadBalancingSettings',
              frontDoorName,
              'loadBalancingSettings1'
            )
          }
          healthProbeSettings: {
            id: resourceId('Microsoft.Network/frontDoors/healthProbeSettings', frontDoorName, 'healthProbeSettings1')
          }
        }
      }
    ]
    frontendEndpoints: [
      {
        name: 'frontendEndpoint1'
        properties: {
          hostName: frontDoorHostName
          sessionAffinityEnabledState: sessionAffinityEnabledState
          sessionAffinityTtlSeconds: sessionAffinityTtlSeconds
        }
      }
    ]
    enabledState: 'Enabled'
  }
}
