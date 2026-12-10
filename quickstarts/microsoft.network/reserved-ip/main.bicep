@description('The name of the resource group containing your existing reserved IP.')
param existingRIPResourceGroupName string

@description('The name of your existing reserved IP.')
param existingRIPName string

@description('Location for all resources.')
param location string = resourceGroup().location

var networkLbPublicName = 'publicLB'
var networkLbPublicFename = 'publicLBFE'
var networkLbPublicFeid = resourceId(
  'Microsoft.Network/loadBalancers/frontendIPConfigurations',
  networkLbPublicName,
  networkLbPublicFename
)
var networkLbPublicBepoolname = 'publicLBBEPool'
var networkLbPublicNatruleSshVmName = 'fg1SSHNat'
var networkLbPublicNatruleSshVmPublicport = '50101'
var networkLbPublicName2 = 'publicLB2'
var networkLbPublicFename2 = 'publicLBFE2'
var networkLbPublicFeid2 = resourceId(
  'Microsoft.Network/loadBalancers/frontendIPConfigurations',
  networkLbPublicName2,
  networkLbPublicFename2
)
var networkLbPublicBepoolname2 = 'publicLBBEPool2'
var networkLbPublicNatruleSshVmName2 = 'fg1SSHNat2'
var networkLbPublicNatruleSshVmPublicport2 = '50101'
var networkPipReservedName = 'goliveARMPIP'
var networkPipReservedId = publicIpAddress.id
var networkPipReservedFqdn = 'golivereservedip'
var networkPipReservedId2 = resourceId(
  existingRIPResourceGroupName,
  'Microsoft.Network/publicIPAddresses/',
  existingRIPName
)

resource publicIpAddress 'Microsoft.Network/publicIPAddresses@2020-11-01' = {
  name: networkPipReservedName
  location: location
  properties: {
    publicIPAllocationMethod: 'Static'
    dnsSettings: {
      domainNameLabel: networkPipReservedFqdn
    }
  }
}

resource loadBalancer 'Microsoft.Network/loadBalancers@2020-11-01' = {
  name: networkLbPublicName
  location: location
  properties: {
    frontendIPConfigurations: [
      {
        name: networkLbPublicFename
        properties: {
          publicIPAddress: {
            id: networkPipReservedId
          }
        }
      }
    ]
    backendAddressPools: [
      {
        name: networkLbPublicBepoolname
      }
    ]
    inboundNatRules: [
      {
        name: networkLbPublicNatruleSshVmName
        properties: {
          frontendIPConfiguration: {
            id: networkLbPublicFeid
          }
          protocol: 'Tcp'
          frontendPort: networkLbPublicNatruleSshVmPublicport
          backendPort: 22
          enableFloatingIP: false
        }
      }
    ]
  }
  dependsOn: [
    publicIpAddress
  ]
}

resource loadBalancer2 'Microsoft.Network/loadBalancers@2020-11-01' = {
  name: networkLbPublicName2
  location: location
  properties: {
    frontendIPConfigurations: [
      {
        name: networkLbPublicFename2
        properties: {
          publicIPAddress: {
            id: networkPipReservedId2
          }
        }
      }
    ]
    backendAddressPools: [
      {
        name: networkLbPublicBepoolname2
      }
    ]
    inboundNatRules: [
      {
        name: networkLbPublicNatruleSshVmName2
        properties: {
          frontendIPConfiguration: {
            id: networkLbPublicFeid2
          }
          protocol: 'Tcp'
          frontendPort: networkLbPublicNatruleSshVmPublicport2
          backendPort: 22
          enableFloatingIP: false
        }
      }
    ]
  }
}
