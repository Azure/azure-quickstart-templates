@description('Azure region where all resources will be created.')
param location string = resourceGroup().location

@description('Name of the Virtual Wan.')
param vwanName string = 'vwan1'

@description('Name of the Virtual hub. A virtual hub is created inside a virtual wan.')
param hub1Name string = 'hub1'

@description('Sample Public Certificate content for Point-to-Site (P2S) authentication in the hub1 (please provide your own value).')
param hub1_PublicCertificate1DataForP2S string = 'MIIC5zCCAc+gAwIBAgIQNDWwgiqIWbNInwqAydmhNDANBgkqhkiG9w0BAQsFADAWMRQwEgYDVQQDDAtQMlNSb290Q2VydDAeFw0yNDA5MjgxNDEwNTBaFw0yNjA5MjgxNDIwNDJaMBYxFDASBgNVBAMMC1AyU1Jvb3RDZXJ0MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEA1j0D+72Q0TSzMpVQTHxfgv8duHzyu6DHdUy1KChV6HmBmqkBCkGo54N1FSfqtfFqyU3UnJbQy/HJDIIjuvnxTHr+oIpxYH1rWz7bga4UKc8TwJpWbitvCsHe1KQCO4gtJP20jHWai/U0QB+Y9iMakQ3hq5vUB218tazVJHptdjnFuExcXMCdW/TYXDWfm6kU6ZaOIHA/VrQ1SWf5fSKvLi9uvFI1p/7vd61yOdKcRV1BDqU/yi+vrwrO+5TMcxHnG13kPBM24pFXZ0xl1sZhIGRVvkVQssar6WHNL/G/OGJAMu/9ncZIzzIRQlVy/zgo0RVVrFEDEJb59eMrEpIxPQIDAQABozEwLzAOBgNVHQ8BAf8EBAMCAgQwHQYDVR0OBBYEFGsnRXeHJsX6w0iGc5KMeZqkS7DIMA0GCSqGSIb3DQEBCwUAA4IBAQAFy4Yv0/cHnLBzCSnDOYJXyHQQ0tDlZdr+rff89gATp2wqd7A8roxC5oz8BSbu6z6YBQnatn8zC9q1OBH2JHG3L2gi+yUQpRV45V4XDRJRMyeYAcyH5pWci1ENrJ2TaYpmUhQbcOYszhAxtet/yVDuUeESCC15q4pHOMMhZM+G+Hy98Znm44XszYZADsLum2lmjGypZ+jAkP3fGO2nTQE7HWGkensRvPGT1xnfd0XSBcBt87+BTc1iMtFetTEExIPoZX9MAPx3Ku7gMECmm//V5+cn+fL2KuAGAre4rbSXYAHXXm+4/U/uTNKAaVcraxQASB+Hw5UNdad5LAG7dghv'

@description('Scale Units for Point-to-Site (S2S) VPN Gateway in the hub1.')
param hub1_P2SvpnGatewayScaleUnit int = 1

var vwanSKU = 'Standard'
var vwanName_var = vwanName
var hub1Name_var = hub1Name
var hub1location = location
var hub1addressPrefix = '10.255.0.0/23'
var spoke1vnetName = 'spoke1'
var spoke2vnetName = 'spoke2'
var policyGroup1Name = 'Marketing'
var policyGroup2Name = 'Sale'
var policyGroup3Name = 'Engineering'
var policyGroup1attributeValue = '${toLower(policyGroup1Name)}.contoso.com'
var policyGroup2attributeValue = '${toLower(policyGroup2Name)}.contoso.com'
var policyGroup3attributeValue = '${toLower(policyGroup3Name)}.contoso.com'
var hub1_P2SvpnClientAddressPoolPrefix1 = '192.168.1.0/24'
var hub1_P2SvpnClientAddressPoolPrefix2 = '192.168.2.0/24'
var hub1_P2SvpnClientAddressPoolPrefix3 = '192.168.3.0/24'
var spoke1vnet = {
  location: hub1location
  name: spoke1vnetName
  addressPrefix1: '10.0.1.0/24'
  subnet1Name: 'subnet1'
  subnet1Prefix: '10.0.1.0/25'
}
var spoke2vnet = {
  location: hub1location
  name: spoke2vnetName
  addressPrefix1: '10.0.2.0/24'
  subnet1Name: 'subnet1'
  subnet1Prefix: '10.0.2.0/25'
}
var hub1connectionNamespoke1 = '${spoke1vnetName}-conn'
var hub1connectionNamespoke2 = '${spoke2vnetName}-conn'

resource spoke1vnet_name 'Microsoft.Network/virtualNetworks@2023-11-01' = {
  name: spoke1vnet.name
  location: spoke1vnet.location
  properties: {
    addressSpace: {
      addressPrefixes: [
        spoke1vnet.addressPrefix1
      ]
    }
    subnets: [
      {
        name: spoke1vnet.subnet1Name
        properties: {
          addressPrefix: spoke1vnet.subnet1Prefix
        }
      }
    ]
  }
  dependsOn: []
}

resource spoke2vnet_name 'Microsoft.Network/virtualNetworks@2023-11-01' = {
  name: spoke2vnet.name
  location: spoke2vnet.location
  properties: {
    addressSpace: {
      addressPrefixes: [
        spoke2vnet.addressPrefix1
      ]
    }
    subnets: [
      {
        name: spoke2vnet.subnet1Name
        properties: {
          addressPrefix: spoke2vnet.subnet1Prefix
        }
      }
    ]
  }
  dependsOn: []
}

resource vwan 'Microsoft.Network/virtualWans@2023-11-01' = {
  name: vwanName_var
  location: hub1location
  properties: {
    type: vwanSKU
    allowVnetToVnetTraffic: true
    allowBranchToBranchTraffic: true
  }
}

resource hub1 'Microsoft.Network/virtualHubs@2023-11-01' = {
  name: hub1Name_var
  location: hub1location
  properties: {
    addressPrefix: hub1addressPrefix
    virtualWan: {
      id: vwan.id
    }
  }
}

resource hub1Name_defaultRouteTable 'Microsoft.Network/virtualHubs/hubRouteTables@2023-11-01' = {
  parent: hub1
  name: 'defaultRouteTable'
  properties: {
    labels: [
      'default'
    ]
  }
}

resource hub1Name_RT_SPOKE 'Microsoft.Network/virtualHubs/hubRouteTables@2023-11-01' = {
  parent: hub1
  name: 'RT_SPOKE'
  properties: {
    labels: [
      'default'
    ]
  }
}

resource hub1Name_hub1connectionNamespoke1 'Microsoft.Network/virtualHubs/hubVirtualNetworkConnections@2023-11-01' = {
  name: '${hub1Name}/${hub1connectionNamespoke1}'
  properties: {
    routingConfiguration: {
      associatedRouteTable: {
        id: hub1Name_RT_SPOKE.id
      }
      propagatedRouteTables: {
        ids: [
          {
            id: hub1Name_RT_SPOKE.id
          }
          {
            id: resourceId('Microsoft.Network/virtualHubs/hubRouteTables', hub1Name, 'defaultRouteTable')
          }
        ]
        labels: [
          'default'
        ]
      }
    }
    remoteVirtualNetwork: {
      id: resourceId('Microsoft.Network/virtualNetworks', spoke1vnet.name)
    }
  }
}

resource hub1Name_hub1connectionNamespoke2 'Microsoft.Network/virtualHubs/hubVirtualNetworkConnections@2023-11-01' = {
  name: '${hub1Name}/${hub1connectionNamespoke2}'
  properties: {
    routingConfiguration: {
      associatedRouteTable: {
        id: hub1Name_RT_SPOKE.id
      }
      propagatedRouteTables: {
        ids: [
          {
            id: hub1Name_RT_SPOKE.id
          }
          {
            id: resourceId('Microsoft.Network/virtualHubs/hubRouteTables', hub1Name, 'defaultRouteTable')
          }
        ]
        labels: [
          'default'
        ]
      }
    }
    remoteVirtualNetwork: {
      id: resourceId('Microsoft.Network/virtualNetworks', spoke2vnet.name)
    }
  }
  dependsOn: [
    hub1Name_hub1connectionNamespoke1
  ]
}

resource hub1Name_P2SvpnServerConfiguration 'Microsoft.Network/vpnServerConfigurations@2023-11-01' = {
  name: '${hub1Name_var}_P2SvpnServerConfiguration'
  location: hub1location
  properties: {
    vpnProtocols: [
      'IkeV2'
      'OpenVPN'
    ]
    vpnAuthenticationTypes: [
      'Certificate'
    ]
    vpnClientRootCertificates: [
      {
        name: 'P2SRootCertHub1'
        publicCertData: hub1_PublicCertificate1DataForP2S
      }
    ]
  }
  dependsOn: [
    vwan
    hub1
  ]
}

resource hub1Name_P2SvpnServerConfiguration_policyGroup1 'Microsoft.Network/vpnServerConfigurations/configurationPolicyGroups@2023-11-01' = {
  parent: hub1Name_P2SvpnServerConfiguration
  name: policyGroup1Name
  properties: {
    isDefault: true
    priority: 0
    policyMembers: [
      {
        name: 'cert authentication'
        attributeType: 'CertificateGroupId'
        attributeValue: policyGroup1attributeValue
      }
    ]
  }
}

resource hub1Name_P2SvpnServerConfiguration_policyGroup2 'Microsoft.Network/vpnServerConfigurations/configurationPolicyGroups@2023-11-01' = {
  parent: hub1Name_P2SvpnServerConfiguration
  name: policyGroup2Name
  properties: {
    isDefault: false
    priority: 1
    policyMembers: [
      {
        name: 'cert authentication'
        attributeType: 'CertificateGroupId'
        attributeValue: policyGroup2attributeValue
      }
    ]
  }
  dependsOn: [
    hub1Name_P2SvpnServerConfiguration_policyGroup1
  ]
}

resource hub1Name_P2SvpnServerConfiguration_policyGroup3 'Microsoft.Network/vpnServerConfigurations/configurationPolicyGroups@2023-11-01' = {
  parent: hub1Name_P2SvpnServerConfiguration
  name: policyGroup3Name
  properties: {
    isDefault: false
    priority: 3
    policyMembers: [
      {
        name: 'cert authentication'
        attributeType: 'CertificateGroupId'
        attributeValue: policyGroup3attributeValue
      }
    ]
  }
  dependsOn: [
    hub1Name_P2SvpnServerConfiguration_policyGroup2
  ]
}

resource hub1Name_P2Sgateway 'Microsoft.Network/p2sVpnGateways@2023-11-01' = {
  name: '${hub1Name_var}_P2Sgateway'
  location: hub1location
  properties: {
    virtualHub: {
      id: hub1.id
    }
    vpnServerConfiguration: {
      id: hub1Name_P2SvpnServerConfiguration.id
    }
    p2SConnectionConfigurations: [
      {
        name: 'hub1_P2SvpnServerConfigGrp1'
        properties: {
          routingConfiguration: {
            associatedRouteTable: {
              id: resourceId('Microsoft.Network/virtualHubs/hubRouteTables', hub1Name, 'defaultRouteTable')
            }
            propagatedRouteTables: {
              labels: [
                'default'
              ]
              ids: [
                {
                  id: resourceId('Microsoft.Network/virtualHubs/hubRouteTables', hub1Name, 'defaultRouteTable')
                }
                {
                  id: resourceId('Microsoft.Network/virtualHubs/hubRouteTables', hub1Name, 'RT_SPOKE')
                }
              ]
            }
          }
          vpnClientAddressPool: {
            addressPrefixes: [
              hub1_P2SvpnClientAddressPoolPrefix1
            ]
          }
          configurationPolicyGroupAssociations: [
            {
              id: hub1Name_P2SvpnServerConfiguration_policyGroup1.id
            }
          ]
          enableInternetSecurity: false
        }
      }
      {
        name: 'hub1_P2SvpnServerConfigGrp2'
        properties: {
          routingConfiguration: {
            associatedRouteTable: {
              id: resourceId('Microsoft.Network/virtualHubs/hubRouteTables', hub1Name, 'defaultRouteTable')
            }
            propagatedRouteTables: {
              labels: [
                'default'
              ]
              ids: [
                {
                  id: resourceId('Microsoft.Network/virtualHubs/hubRouteTables', hub1Name, 'defaultRouteTable')
                }
                {
                  id: resourceId('Microsoft.Network/virtualHubs/hubRouteTables', hub1Name, 'RT_SPOKE')
                }
              ]
            }
          }
          vpnClientAddressPool: {
            addressPrefixes: [
              hub1_P2SvpnClientAddressPoolPrefix2
            ]
          }
          configurationPolicyGroupAssociations: [
            {
              id: hub1Name_P2SvpnServerConfiguration_policyGroup2.id
            }
          ]
          enableInternetSecurity: false
        }
      }
      {
        name: 'hub1_P2SvpnServerConfigGrp3'
        properties: {
          routingConfiguration: {
            associatedRouteTable: {
              id: resourceId('Microsoft.Network/virtualHubs/hubRouteTables', hub1Name, 'defaultRouteTable')
            }
            propagatedRouteTables: {
              labels: [
                'default'
              ]
              ids: [
                {
                  id: resourceId('Microsoft.Network/virtualHubs/hubRouteTables', hub1Name, 'defaultRouteTable')
                }
                {
                  id: resourceId('Microsoft.Network/virtualHubs/hubRouteTables', hub1Name, 'RT_SPOKE')
                }
              ]
            }
          }
          vpnClientAddressPool: {
            addressPrefixes: [
              hub1_P2SvpnClientAddressPoolPrefix3
            ]
          }
          configurationPolicyGroupAssociations: [
            {
              id: hub1Name_P2SvpnServerConfiguration_policyGroup3.id
            }
          ]
          enableInternetSecurity: false
        }
      }
    ]
    vpnGatewayScaleUnit: hub1_P2SvpnGatewayScaleUnit
    isRoutingPreferenceInternet: false
  }
}
