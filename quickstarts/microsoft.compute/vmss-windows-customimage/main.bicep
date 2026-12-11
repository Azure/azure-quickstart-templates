@description('The Name of the VM Scale Set')
param vmSSName string

@description('Number of VM instances to create in the scale set')
param instanceCount int

@description('The size of the VM instances Created')
@allowed([
  'Standard_D2_v3'
  'Standard_D2s_v3'
  'Standard_D2_v3'
  'Standard_D2s_v3'
  'Standard_D4_v3'
  'Standard_D4s_v3'
  'Standard_D8_v3'
  'Standard_D8s_v3'
  'Standard_D4_v3'
  'Standard_D4s_v3'
  'Standard_D4_v3'
  'Standard_D4s_v3'
  'Standard_D8_v3'
  'Standard_D8s_v3'
  'Standard_D16_v3'
  'Standard_D16s_v3'
])
param vmSize string

@description('The Prefix for the DNS name of the new IP Address created')
param dnsNamePrefix string

@description('The Username of the administrative user for each VM instance created')
param adminUsername string

@secure()
@description('The Password of the administrative user for each VM instance created')
param adminPassword string

@description('The source of the blob containing the custom image')
param sourceImageVhdUri string

@description('The front end port to load balance')
param frontEndLBPort int = 80

@description('The back end port to load balance')
param backEndLBPort int = 80

@description('The interval between load balancer health probes')
param probeIntervalInSeconds int = 15

@description('The number of probes that need to fail before a VM instance is deemed unhealthy')
param numberOfProbes int = 5

@description('The path used for the load balancer health probe')
param probeRequestPath string = '/iisstart.htm'

var addressPrefix = '10.0.0.0/16'
var subnetName = 'Subnet'
var subnetPrefix = '10.0.0.0/24'
var virtualNetworkName = 'vmssvnet'
var subnetRef = resourceId('Microsoft.Network/virtualNetworks/subnets', virtualNetworkName, subnetName)
var publicIPAddressName = 'publicip1'
var publicIPAddressID = resourceId('Microsoft.Network/publicIPAddresses', publicIPAddressName)
var lbName = 'loadBalancer1'
var lbID = resourceId('Microsoft.Network/loadBalancers', lbName)
var lbFEName = 'loadBalancerFrontEnd'
var lbWebProbeName = 'loadBalancerWebProbe'
var lbBEAddressPool = 'loadBalancerBEAddressPool'
var lbFEIPConfigID = concat(lbID, '/frontendIPConfigurations/', lbFEName)
var lbBEAddressPoolID = concat(lbID, '/backendAddressPools/', lbBEAddressPool)
var lbWebProbeID = concat(lbID, '/probes/', lbWebProbeName)
var imageName = 'myCustomImage'

resource image 'Microsoft.Compute/images@2017-03-30' = {
  name: imageName
  location: resourceGroup().location
  properties: {
    storageProfile: {
      osDisk: {
        osType: 'Windows'
        osState: 'Generalized'
        blobUri: sourceImageVhdUri
        storageAccountType: 'Standard_LRS'
      }
    }
  }
}

resource virtualNetwork 'Microsoft.Network/virtualNetworks@2017-04-01' = {
  name: virtualNetworkName
  location: resourceGroup().location
  properties: {
    addressSpace: {
      addressPrefixes: [
        addressPrefix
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

resource publicIPAddress 'Microsoft.Network/publicIPAddresses@2017-04-01' = {
  name: publicIPAddressName
  location: resourceGroup().location
  properties: {
    publicIPAllocationMethod: 'Dynamic'
    dnsSettings: {
      domainNameLabel: dnsNamePrefix
    }
  }
}

resource loadBalancer 'Microsoft.Network/loadBalancers@2017-04-01' = {
  name: lbName
  location: resourceGroup().location
  dependsOn: [
    publicIPAddress
  ]
  properties: {
    frontendIPConfigurations: [
      {
        name: lbFEName
        properties: {
          publicIPAddress: {
            id: publicIPAddressID
          }
        }
      }
    ]
    backendAddressPools: [
      {
        name: lbBEAddressPool
      }
    ]
    loadBalancingRules: [
      {
        name: 'weblb'
        properties: {
          frontendIPConfiguration: {
            id: lbFEIPConfigID
          }
          backendAddressPool: {
            id: lbBEAddressPoolID
          }
          probe: {
            id: lbWebProbeID
          }
          protocol: 'Tcp'
          frontendPort: frontEndLBPort
          backendPort: backEndLBPort
          enableFloatingIP: false
        }
      }
    ]
    probes: [
      {
        name: lbWebProbeName
        properties: {
          protocol: 'Http'
          port: backEndLBPort
          intervalInSeconds: probeIntervalInSeconds
          numberOfProbes: numberOfProbes
          requestPath: probeRequestPath
        }
      }
    ]
  }
}

resource scaleSet 'Microsoft.Compute/virtualMachineScaleSets@2017-03-30' = {
  name: vmSSName
  location: resourceGroup().location
  dependsOn: [
    loadBalancer
    virtualNetwork
    image
  ]
  sku: {
    name: vmSize
    tier: 'Standard'
    capacity: instanceCount
  }
  properties: {
    // The original template supplies a string, not a boolean.
    overprovision: any('true')
    upgradePolicy: {
      mode: 'Manual'
    }
    virtualMachineProfile: {
      storageProfile: {
        imageReference: {
          id: resourceId('Microsoft.Compute/images', imageName)
        }
      }
      osProfile: {
        computerNamePrefix: vmSSName
        adminUsername: adminUsername
        adminPassword: adminPassword
      }
      networkProfile: {
        networkInterfaceConfigurations: [
          {
            name: 'nic1'
            properties: {
              primary: true
              ipConfigurations: [
                {
                  name: 'ip1'
                  properties: {
                    subnet: {
                      id: subnetRef
                    }
                    loadBalancerBackendAddressPools: [
                      {
                        id: lbBEAddressPoolID
                      }
                    ]
                  }
                }
              ]
            }
          }
        ]
      }
    }
  }
}

output fqdn string = reference(publicIPAddressID, '2017-04-01').dnsSettings.fqdn
