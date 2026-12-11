@description('The name of the frontdoor resource.')
param frontDoorName string

@description('Details of the backend pool 1 for the Azure Front Door')
param backendPools1 object

@description('Details of the backend pool 2 for the Azure Front Door')
param backendPools2 object

var frontdoorLocation = 'global'
var frontDoorSuffix = ((toLower(environment().name) == 'azureusgovernment')
  ? 'azurefd.us'
  : environment().suffixes.azureFrontDoorEndpointSuffix)
var frontDoorHostName = concat(toLower(frontDoorName), '.', frontDoorSuffix)

resource frontDoor 'Microsoft.Network/frontDoors@2020-01-01' = {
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
            'Https'
          ]
          patternsToMatch: [
            '/*'
            '/site1/*'
          ]
          routeConfiguration: {
            '@odata.type': '#Microsoft.Azure.FrontDoor.Models.FrontdoorForwardingConfiguration'
            forwardingProtocol: 'MatchRequest'
            backendPool: {
              id: resourceId('Microsoft.Network/frontDoors/backendPools', frontDoorName, backendPools1.name)
            }
          }
          enabledState: 'Enabled'
        }
      }
      {
        name: 'routingRule2'
        properties: {
          frontendEndpoints: [
            {
              id: resourceId('Microsoft.Network/frontDoors/frontendEndpoints', frontDoorName, 'frontendEndpoint1')
            }
          ]
          acceptedProtocols: [
            'Https'
          ]
          patternsToMatch: [
            '/site2/*'
          ]
          routeConfiguration: {
            '@odata.type': '#Microsoft.Azure.FrontDoor.Models.FrontdoorForwardingConfiguration'
            forwardingProtocol: 'MatchRequest'
            backendPool: {
              id: resourceId('Microsoft.Network/frontDoors/backendPools', frontDoorName, backendPools2.name)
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
      {
        name: 'healthProbeSettings2'
        properties: {
          path: '/'
          protocol: 'Https'
          intervalInSeconds: 60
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
      {
        name: 'loadBalancingSettings2'
        properties: {
          sampleSize: 2
          successfulSamplesRequired: 1
        }
      }
    ]
    backendPools: [
      {
        name: backendPools1.name
        properties: {
          backends: [
            for backend in backendPools1.backends: {
              address: backend.address
              httpPort: backend.httpPort
              httpsPort: backend.httpsPort
              weight: backend.weight
              priority: backend.priority
              enabledState: backend.enabledState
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
      {
        name: backendPools2.name
        properties: {
          backends: [
            for backend in backendPools2.backends: {
              address: backend.address
              httpPort: backend.httpPort
              httpsPort: backend.httpsPort
              weight: backend.weight
              priority: backend.priority
              enabledState: backend.enabledState
            }
          ]
          loadBalancingSettings: {
            id: resourceId(
              'Microsoft.Network/frontDoors/loadBalancingSettings',
              frontDoorName,
              'loadBalancingSettings2'
            )
          }
          healthProbeSettings: {
            id: resourceId('Microsoft.Network/frontDoors/healthProbeSettings', frontDoorName, 'healthProbeSettings2')
          }
        }
      }
    ]
    frontendEndpoints: [
      {
        name: 'frontendEndpoint1'
        properties: {
          hostName: frontDoorHostName
          sessionAffinityEnabledState: 'Disabled'
          sessionAffinityTtlSeconds: 0
        }
      }
    ]
    enabledState: 'Enabled'
  }
}
