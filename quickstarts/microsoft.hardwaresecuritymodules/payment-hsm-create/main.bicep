@description('Azure Payment HSM resource name')
param resourceName string = 'myPaymentHSM'

@description('stamp id')
param stampId string = 'stamp1'

@description('Location for all resources.')
param location string = resourceGroup().location

@description('PayShield SKU name.')
@allowed([
  'payShield10K_LMK1_CPS60'
  'payShield10K_LMK1_CPS250'
  'payShield10K_LMK1_CPS2500'
  'payShield10K_LMK2_CPS60'
  'payShield10K_LMK2_CPS250'
  'payShield10K_LMK2_CPS2500'
])
param skuName string = 'payShield10K_LMK1_CPS60'

@description('Virtual network name')
param vnetName string = 'myVNET'

@description('Virtual network address prefix')
param vnetAddressPrefix string = '10.0.0.0/16'

@description('Subnet name')
param hsmSubnetName string = 'myHSMSubnet'

@description('Subnet prefix')
param hsmSubnetPrefix string = '10.0.0.0/24'

resource resource 'Microsoft.HardwareSecurityModules/dedicatedHSMs@2021-11-30' = {
  name: resourceName
  location: location
  sku: {
    name: skuName
  }
  properties: {
    networkProfile: {
      subnet: {
        id: subnets.id
      }
    }
    managementNetworkProfile: {
      subnet: {
        id: subnets.id
      }
    }
    stampId: stampId
  }
}

resource vnet 'Microsoft.Network/virtualNetworks@2020-11-01' = {
  name: vnetName
  location: location
  tags: {
    fastpathenabled: 'true'
  }
  properties: {
    addressSpace: {
      addressPrefixes: [
        vnetAddressPrefix
      ]
    }
    enableDdosProtection: false
  }
}

resource subnets 'Microsoft.Network/virtualNetworks/subnets@2020-11-01' = {
  parent: vnet
  name: hsmSubnetName
  properties: {
    addressPrefix: hsmSubnetPrefix
    delegations: [
      {
        name: 'Microsoft.HardwareSecurityModules.dedicatedHSMs'
        properties: {
          serviceName: 'Microsoft.HardwareSecurityModules/dedicatedHSMs'
        }
      }
    ]
    privateEndpointNetworkPolicies: 'Enabled'
    privateLinkServiceNetworkPolicies: 'Enabled'
  }
}
