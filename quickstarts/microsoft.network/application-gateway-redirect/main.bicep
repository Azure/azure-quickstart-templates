@description('virtual network name')
param virtualNetworkName string

@description('virtual network address range')
param vnetAddressPrefix string = '10.0.0.0/16'

@description('Subnet Name')
param subnetName string = 'subnet1'

@description('Subnet prefix')
param subnetPrefix string = '10.0.0.0/24'

@description('application gateway name')
param applicationGatewayName string = 'applicationGateway1'

@description('Sku Name')
@allowed([
  'Standard_Small'
  'Standard_Medium'
  'Standard_Large'
])
param skuName string = 'Standard_Medium'

@description('application gateway instance count')
param capacity int = 2

@description('IP Address for Backend Server 1')
param backendIpAddress1 string

@description('IP Address for Backend Server 2')
param backendIpAddress2 string

@description('Path match string for Path Rule 1')
param pathMatch1 string

@description('Base-64 encoded form of the .pfx file')
param certData string

@description('Password for .pfx certificate')
@secure()
param certPassword string

@description('Location for all resources.')
param location string = resourceGroup().location

var publicIPAddressName = 'publicIp${applicationGatewayName}'

resource publicIPAddress 'Microsoft.Network/publicIPAddresses@2020-05-01' = {
  name: publicIPAddressName
  location: location
  properties: {
    publicIPAllocationMethod: 'Dynamic'
  }
}

resource virtualNetwork 'Microsoft.Network/virtualNetworks@2020-05-01' = {
  name: virtualNetworkName
  location: location
  properties: {
    addressSpace: {
      addressPrefixes: [
        vnetAddressPrefix
      ]
    }
    subnets: [
      {
        name: subnetName
        properties: {
          addressPrefix: subnetPrefix
        }
      }
    ]
  }
}

resource applicationGateway 'Microsoft.Network/applicationGateways@2020-05-01' = {
  name: applicationGatewayName
  location: location
  properties: {
    sku: {
      name: skuName
      tier: 'Standard'
      capacity: capacity
    }
    sslCertificates: [
      {
        name: 'appGatewaySslCert'
        properties: {
          data: certData
          password: certPassword
        }
      }
    ]
    gatewayIPConfigurations: [
      {
        name: 'appGatewayIpConfig'
        properties: {
          subnet: {
            id: resourceId('Microsoft.Network/virtualNetworks/subnets', virtualNetworkName, subnetName)
          }
        }
      }
    ]
    frontendIPConfigurations: [
      {
        name: 'appGatewayFrontendIP'
        properties: {
          PublicIPAddress: {
            id: publicIPAddress.id
          }
        }
      }
    ]
    frontendPorts: [
      {
        name: 'appGatewayFrontendHttpPort1'
        properties: {
          Port: 80
        }
      }
      {
        name: 'appGatewayFrontendHttpsPort1'
        properties: {
          Port: 443
        }
      }
      {
        name: 'appGatewayFrontendHttpPort2'
        properties: {
          Port: 8080
        }
      }
    ]
    backendAddressPools: [
      {
        name: 'appGatewayBackendPool1'
        properties: {
          BackendAddresses: [
            {
              IpAddress: backendIpAddress1
            }
          ]
        }
      }
      {
        name: 'appGatewayBackendPool2'
        properties: {
          BackendAddresses: [
            {
              IpAddress: backendIpAddress2
            }
          ]
        }
      }
    ]
    backendHttpSettingsCollection: [
      {
        name: 'appGatewayBackendHttpSettings'
        properties: {
          Port: 80
          Protocol: 'Http'
        }
      }
    ]
    httpListeners: [
      {
        name: 'appGatewayHttpListener1'
        properties: {
          FrontendIPConfiguration: {
            id: resourceId(
              'Microsoft.Network/applicationGateways/frontendIPConfigurations',
              applicationGatewayName,
              'appGatewayFrontendIP'
            )
          }
          FrontendPort: {
            id: resourceId(
              'Microsoft.Network/applicationGateways/frontendPorts',
              applicationGatewayName,
              'appGatewayFrontendHttpPort1'
            )
          }
          Protocol: 'Http'
        }
      }
      {
        name: 'appGatewayHttpsListener1'
        properties: {
          FrontendIPConfiguration: {
            id: resourceId(
              'Microsoft.Network/applicationGateways/frontendIPConfigurations',
              applicationGatewayName,
              'appGatewayFrontendIP'
            )
          }
          FrontendPort: {
            id: resourceId(
              'Microsoft.Network/applicationGateways/frontendPorts',
              applicationGatewayName,
              'appGatewayFrontendHttpsPort1'
            )
          }
          Protocol: 'Https'
          SslCertificate: {
            id: resourceId(
              'Microsoft.Network/applicationGateways/sslCertificates',
              applicationGatewayName,
              'appGatewaySslCert'
            )
          }
        }
      }
      {
        name: 'appGatewayHttpListener2'
        properties: {
          FrontendIPConfiguration: {
            id: resourceId(
              'Microsoft.Network/applicationGateways/frontendIPConfigurations',
              applicationGatewayName,
              'appGatewayFrontendIP'
            )
          }
          FrontendPort: {
            id: resourceId(
              'Microsoft.Network/applicationGateways/frontendPorts',
              applicationGatewayName,
              'appGatewayFrontendHttpPort2'
            )
          }
          Protocol: 'Http'
        }
      }
    ]
    redirectConfigurations: [
      {
        Name: 'redirectConfig1'
        properties: {
          redirectType: 'Temporary'
          targetListener: {
            id: resourceId(
              'Microsoft.Network/applicationGateways/httpListeners',
              applicationGatewayName,
              'appGatewayHttpsListener1'
            )
          }
        }
      }
      {
        Name: 'redirectConfig2'
        properties: {
          redirectType: 'Temporary'
          targetUrl: 'http://www.bing.com'
        }
      }
    ]
    urlPathMaps: [
      {
        name: 'urlPathMap1'
        properties: {
          defaultRedirectConfiguration: {
            id: resourceId(
              'Microsoft.Network/applicationGateways/redirectConfigurations',
              applicationGatewayName,
              'redirectConfig2'
            )
          }
          pathRules: [
            {
              name: 'pathRule1'
              properties: {
                paths: [
                  pathMatch1
                ]
                redirectConfiguration: {
                  id: resourceId(
                    'Microsoft.Network/applicationGateways/redirectConfigurations',
                    applicationGatewayName,
                    'redirectConfig1'
                  )
                }
              }
            }
          ]
        }
      }
    ]
    requestRoutingRules: [
      {
        Name: 'rule1'
        properties: {
          RuleType: 'Basic'
          httpListener: {
            id: resourceId(
              'Microsoft.Network/applicationGateways/httpListeners',
              applicationGatewayName,
              'appGatewayHttpListener1'
            )
          }
          redirectConfiguration: {
            id: resourceId(
              'Microsoft.Network/applicationGateways/redirectConfigurations',
              applicationGatewayName,
              'redirectConfig1'
            )
          }
        }
      }
      {
        Name: 'rule2'
        properties: {
          RuleType: 'Basic'
          httpListener: {
            id: resourceId(
              'Microsoft.Network/applicationGateways/httpListeners/',
              applicationGatewayName,
              'appGatewayHttpsListener1'
            )
          }
          backendAddressPool: {
            id: resourceId(
              'Microsoft.Network/applicationGateways/backendAddressPools/',
              applicationGatewayName,
              'appGatewayBackendPool1'
            )
          }
          backendHttpSettings: {
            id: resourceId(
              'Microsoft.Network/applicationGateways/backendHttpSettingsCollection/',
              applicationGatewayName,
              'appGatewayBackendHttpSettings'
            )
          }
        }
      }
      {
        Name: 'rule3'
        properties: {
          RuleType: 'PathBasedRouting'
          httpListener: {
            id: resourceId(
              'Microsoft.Network/applicationGateways/httpListeners/',
              applicationGatewayName,
              'appGatewayHttpListener2'
            )
          }
          urlPathMap: {
            id: resourceId('Microsoft.Network/applicationGateways/urlPathMaps/', applicationGatewayName, 'urlPathMap1')
          }
        }
      }
    ]
  }
  dependsOn: [
    virtualNetwork
  ]
}
