@description('Location of the Cluster')
param location string = resourceGroup().location

@description('Name of your cluster - Between 3 and 23 characters. Letters and numbers only')
param clusterName string

@description('Remote desktop user Id')
param adminUsername string

@description('Remote desktop user password. Must be a strong password')
@secure()
param adminPassword string

@description('VM image Publisher')
param vmImagePublisher string = 'MicrosoftWindowsServer'

@description('VM image offer')
param vmImageOffer string = 'WindowsServer'

@description('VM image SKU')
param vmImageSku string = '2019-Datacenter'

@description('VM image version')
param vmImageVersion string = 'latest'

@description('Input endpoint1 for the application to use. Replace it with what your application uses')
param loadBalancedAppPort1 int = 80

@description('Input endpoint2 for the application to use. Replace it with what your application uses')
param loadBalancedAppPort2 int = 8081

@description('Protection level.Three values are allowed - EncryptAndSign, Sign, None. It is best to keep the default of EncryptAndSign, unless you have a need not to')
@allowed([
  'None'
  'Sign'
  'EncryptAndSign'
])
param clusterProtectionLevel string = 'EncryptAndSign'

@description('The store name where the cert will be deployed in the virtual machine')
@allowed([
  'My'
])
param certificateStoreValue string = 'My'

@description('X.509 SHA-1 Certificate Thumbprint')
param certificateThumbprint string

@description('Resource Id of the key vault, is should be in the format of /subscriptions/<Sub ID>/resourceGroups/<Resource group name>/providers/Microsoft.KeyVault/vaults/<vault name>')
param sourceVaultValue string

@description('Refers to the location URL in your key vault where the certificate was uploaded.>')
param certificateUrlValue string

@description('Replication option for the VM image disks')
@allowed([
  'Standard_LRS'
  'StandardSSD_LRS'
])
param diskType string = 'StandardSSD_LRS'

@description('Replication option for the support log storage account')
@allowed([
  'Standard_LRS'
  'Standard_GRS'
])
param supportLogStorageAccountType string = 'Standard_LRS'

@description('Instance count for node type')
param nt0InstanceCount int = 5

@description('Instance count for node type')
param nt1InstanceCount int = 5

@description('Instance count for node type')
param nt2InstanceCount int = 5

var dnsName = toLower(clusterName)
var vmName = 'vm'
var virtualNetworkName = 'VNet'
var addressPrefix = '10.0.0.0/16'
var nicName = 'NIC'
var lbIPName = 'PublicIP-LB-FE'
var overProvision = 'false'
var nodeSettings = [
  {
    applicationStartPort: '20000'
    applicationEndPort: '30000'
    ephemeralStartPort: '49152'
    ephemeralEndPort: '65534'
    fabricTcpGatewayPort: '19000'
    fabricHttpGatewayPort: '19080'
    vmNodeTypeName: toLower('SF${vmName}')
    vmNodeTypeSize: 'Standard_D2_v3'
    instanceCount: nt0InstanceCount
  }
  {
    applicationStartPort: '20000'
    applicationEndPort: '30000'
    ephemeralStartPort: '49152'
    ephemeralEndPort: '65534'
    fabricTcpGatewayPort: '19000'
    fabricHttpGatewayPort: '19080'
    vmNodeTypeName: toLower('NT1${vmName}')
    vmNodeTypeSize: 'Standard_D2_v3'
    instanceCount: nt1InstanceCount
  }
  {
    applicationStartPort: '20000'
    applicationEndPort: '30000'
    ephemeralStartPort: '49152'
    ephemeralEndPort: '65534'
    fabricTcpGatewayPort: '19000'
    fabricHttpGatewayPort: '19080'
    vmNodeTypeName: toLower('NT2${vmName}')
    vmNodeTypeSize: 'Standard_D2_v3'
    instanceCount: nt2InstanceCount
  }
]
var subnetSettings = [
  {
    subnetName: 'Subnet-0'
    subnetPrefix: '10.0.0.0/24'
  }
  {
    subnetName: 'Subnet-1'
    subnetPrefix: '10.0.1.0/24'
  }
  {
    subnetName: 'Subnet-2'
    subnetPrefix: '10.0.2.0/24'
  }
]
var supportLogStorageAccountName = toLower('${uniqueString(resourceGroup().id)}2')
var lbIPNameUrl = '${lbIPName}-0'

resource supportLogStorageAccount 'Microsoft.Storage/storageAccounts@2023-05-01' = {
  name: supportLogStorageAccountName
  location: location
  properties: {}
  kind: 'Storage'
  sku: {
    name: supportLogStorageAccountType
  }
  tags: {
    resourceType: 'Service Fabric'
    clusterName: clusterName
  }
}

resource virtualNetwork 'Microsoft.Network/virtualNetworks@2024-05-01' = {
  name: virtualNetworkName
  location: location
  properties: {
    addressSpace: {
      addressPrefixes: [
        addressPrefix
      ]
    }
    subnets: [
      for item in subnetSettings: {
        name: item.subnetName
        properties: {
          addressPrefix: item.subnetPrefix
          networkSecurityGroup: {
            id: resourceId('Microsoft.Network/networkSecurityGroups', 'nsg-${item.subnetName}')
          }
        }
      }
    ]
  }
  tags: {
    resourceType: 'Service Fabric'
    clusterName: clusterName
  }
  dependsOn: [
    networkSecurityGroup0
    networkSecurityGroup1
    networkSecurityGroup2
  ]
}

resource loadBalancerPublicIp0 'Microsoft.Network/publicIPAddresses@2024-05-01' = {
  name: '${lbIPName}-0'
  location: location
  properties: {
    dnsSettings: {
      domainNameLabel: dnsName
    }
    publicIPAllocationMethod: 'Dynamic'
  }
  tags: {
    resourceType: 'Service Fabric'
    clusterName: clusterName
  }
}

resource loadBalancer0 'Microsoft.Network/loadBalancers@2024-05-01' = {
  name: 'LB-${clusterName}-${nodeSettings[0].vmNodeTypeName}'
  location: location
  properties: {
    frontendIPConfigurations: [
      {
        name: 'LoadBalancerIPConfig'
        properties: {
          publicIPAddress: {
            id: loadBalancerPublicIp0.id
          }
        }
      }
    ]
    backendAddressPools: [
      {
        name: 'LoadBalancerBEAddressPool'
        properties: {}
      }
    ]
    loadBalancingRules: [
      {
        name: 'LBRule'
        properties: {
          backendAddressPool: {
            id: resourceId(
              'Microsoft.Network/loadBalancers/backendAddressPools',
              'LB-${clusterName}-${nodeSettings[0].vmNodeTypeName}',
              'LoadBalancerBEAddressPool'
            )
          }
          backendPort: nodeSettings[0].fabricTcpGatewayPort
          enableFloatingIP: false
          frontendIPConfiguration: {
            id: resourceId(
              'Microsoft.Network/loadBalancers/frontendIPConfigurations',
              'LB-${clusterName}-${nodeSettings[0].vmNodeTypeName}',
              'LoadBalancerIPConfig'
            )
          }
          frontendPort: nodeSettings[0].fabricTcpGatewayPort
          idleTimeoutInMinutes: 5
          probe: {
            id: resourceId(
              'Microsoft.Network/loadBalancers/probes',
              'LB-${clusterName}-${nodeSettings[0].vmNodeTypeName}',
              'FabricGatewayProbe'
            )
          }
          protocol: 'Tcp'
        }
      }
      {
        name: 'LBHttpRule'
        properties: {
          backendAddressPool: {
            id: resourceId(
              'Microsoft.Network/loadBalancers/backendAddressPools',
              'LB-${clusterName}-${nodeSettings[0].vmNodeTypeName}',
              'LoadBalancerBEAddressPool'
            )
          }
          backendPort: nodeSettings[0].fabricHttpGatewayPort
          enableFloatingIP: false
          frontendIPConfiguration: {
            id: resourceId(
              'Microsoft.Network/loadBalancers/frontendIPConfigurations',
              'LB-${clusterName}-${nodeSettings[0].vmNodeTypeName}',
              'LoadBalancerIPConfig'
            )
          }
          frontendPort: nodeSettings[0].fabricHttpGatewayPort
          idleTimeoutInMinutes: 5
          probe: {
            id: resourceId(
              'Microsoft.Network/loadBalancers/probes',
              'LB-${clusterName}-${nodeSettings[0].vmNodeTypeName}',
              'FabricHttpGatewayProbe'
            )
          }
          protocol: 'Tcp'
        }
      }
      {
        name: 'AppPortLBRule1'
        properties: {
          backendAddressPool: {
            id: resourceId(
              'Microsoft.Network/loadBalancers/backendAddressPools',
              'LB-${clusterName}-${nodeSettings[0].vmNodeTypeName}',
              'LoadBalancerBEAddressPool'
            )
          }
          backendPort: loadBalancedAppPort1
          enableFloatingIP: false
          frontendIPConfiguration: {
            id: resourceId(
              'Microsoft.Network/loadBalancers/frontendIPConfigurations',
              'LB-${clusterName}-${nodeSettings[0].vmNodeTypeName}',
              'LoadBalancerIPConfig'
            )
          }
          frontendPort: loadBalancedAppPort1
          idleTimeoutInMinutes: 5
          probe: {
            id: resourceId(
              'Microsoft.Network/loadBalancers/probes',
              'LB-${clusterName}-${nodeSettings[0].vmNodeTypeName}',
              'AppPortProbe1'
            )
          }
          protocol: 'Tcp'
        }
      }
      {
        name: 'AppPortLBRule2'
        properties: {
          backendAddressPool: {
            id: resourceId(
              'Microsoft.Network/loadBalancers/backendAddressPools',
              'LB-${clusterName}-${nodeSettings[0].vmNodeTypeName}',
              'LoadBalancerBEAddressPool'
            )
          }
          backendPort: loadBalancedAppPort2
          enableFloatingIP: false
          frontendIPConfiguration: {
            id: resourceId(
              'Microsoft.Network/loadBalancers/frontendIPConfigurations',
              'LB-${clusterName}-${nodeSettings[0].vmNodeTypeName}',
              'LoadBalancerIPConfig'
            )
          }
          frontendPort: loadBalancedAppPort2
          idleTimeoutInMinutes: 5
          probe: {
            id: resourceId(
              'Microsoft.Network/loadBalancers/probes',
              'LB-${clusterName}-${nodeSettings[0].vmNodeTypeName}',
              'AppPortProbe1'
            )
          }
          protocol: 'Tcp'
        }
      }
    ]
    probes: [
      {
        name: 'FabricGatewayProbe'
        properties: {
          intervalInSeconds: 5
          numberOfProbes: 2
          port: nodeSettings[0].fabricTcpGatewayPort
          protocol: 'Tcp'
        }
      }
      {
        name: 'FabricHttpGatewayProbe'
        properties: {
          intervalInSeconds: 5
          numberOfProbes: 2
          port: nodeSettings[0].fabricHttpGatewayPort
          protocol: 'Tcp'
        }
      }
      {
        name: 'AppPortProbe1'
        properties: {
          intervalInSeconds: 5
          numberOfProbes: 2
          port: loadBalancedAppPort1
          protocol: 'Tcp'
        }
      }
      {
        name: 'AppPortProbe2'
        properties: {
          intervalInSeconds: 5
          numberOfProbes: 2
          port: loadBalancedAppPort2
          protocol: 'Tcp'
        }
      }
    ]
    inboundNatPools: [
      {
        name: 'LoadBalancerBEAddressNatPool'
        properties: {
          backendPort: 3389
          frontendIPConfiguration: {
            id: resourceId(
              'Microsoft.Network/loadBalancers/frontendIPConfigurations',
              'LB-${clusterName}-${nodeSettings[0].vmNodeTypeName}',
              'LoadBalancerIPConfig'
            )
          }
          frontendPortRangeEnd: 4500
          frontendPortRangeStart: 3389
          protocol: 'Tcp'
        }
      }
    ]
  }
  tags: {
    resourceType: 'Service Fabric'
    clusterName: clusterName
  }
}

resource networkSecurityGroup0 'Microsoft.Network/networkSecurityGroups@2024-05-01' = {
  name: 'nsg-${subnetSettings[0].subnetName}'
  location: location
  properties: {
    securityRules: [
      {
        name: 'allowSvcFabSMB'
        properties: {
          access: 'Allow'
          destinationAddressPrefix: '*'
          destinationPortRange: '445'
          direction: 'Inbound'
          priority: 3950
          protocol: '*'
          sourceAddressPrefix: 'VirtualNetwork'
          sourcePortRange: '*'
          description: 'allow SMB traffic within the net, used by fabric to move packages around'
        }
      }
      {
        name: 'allowSvcFabCluser'
        properties: {
          access: 'Allow'
          destinationAddressPrefix: '*'
          destinationPortRange: '1025-1027'
          direction: 'Inbound'
          priority: 3920
          protocol: '*'
          sourceAddressPrefix: 'VirtualNetwork'
          sourcePortRange: '*'
          description: 'allow ports within vnet that are used by the fabric to talk between nodes'
        }
      }
      {
        name: 'allowSvcFabEphemeral'
        properties: {
          access: 'Allow'
          destinationAddressPrefix: '*'
          destinationPortRange: '${nodeSettings[0].ephemeralStartPort}-${nodeSettings[0].ephemeralEndPort}'
          direction: 'Inbound'
          priority: 3930
          protocol: '*'
          sourceAddressPrefix: 'VirtualNetwork'
          sourcePortRange: '*'
          description: 'allow fabric ephemeral ports within the vnet'
        }
      }
      {
        name: 'allowSvcFabPortal'
        properties: {
          access: 'Allow'
          destinationAddressPrefix: '*'
          destinationPortRange: nodeSettings[0].fabricHttpGatewayPort
          direction: 'Inbound'
          priority: 3900
          protocol: '*'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          description: 'allow port used to access the fabric cluster web portal'
        }
      }
      {
        name: 'allowSvcFabClient'
        properties: {
          access: 'Allow'
          destinationAddressPrefix: '*'
          destinationPortRange: nodeSettings[0].fabricTcpGatewayPort
          direction: 'Inbound'
          priority: 3910
          protocol: '*'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          description: 'allow port used by the fabric client (includes powershell)'
        }
      }
      {
        name: 'allowSvcFabApplication'
        properties: {
          access: 'Allow'
          destinationAddressPrefix: '*'
          destinationPortRange: '${nodeSettings[0].applicationStartPort}-${nodeSettings[0].applicationEndPort}'
          direction: 'Inbound'
          priority: 3940
          protocol: '*'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          description: 'allow fabric application ports within the vnet'
        }
      }
      {
        name: 'blockAll'
        properties: {
          access: 'Deny'
          destinationAddressPrefix: '*'
          destinationPortRange: '*'
          direction: 'Inbound'
          priority: 4095
          protocol: '*'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          description: 'block all traffic except what we\'ve explicitly allowed'
        }
      }
      {
        name: 'allowVNetRDP'
        properties: {
          access: 'Allow'
          destinationAddressPrefix: '*'
          destinationPortRange: '3389-4500'
          direction: 'Inbound'
          priority: 3960
          protocol: '*'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          description: 'allow RDP within the net'
        }
      }
      {
        name: 'allowAppPort1'
        properties: {
          access: 'Allow'
          destinationAddressPrefix: '*'
          destinationPortRange: loadBalancedAppPort1
          direction: 'Inbound'
          priority: 2001
          protocol: '*'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          description: 'allow public application port 1'
        }
      }
      {
        name: 'allowAppPort2'
        properties: {
          access: 'Allow'
          destinationAddressPrefix: '*'
          destinationPortRange: loadBalancedAppPort2
          direction: 'Inbound'
          priority: 2002
          protocol: '*'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          description: 'allow public application port 2'
        }
      }
    ]
  }
  tags: {
    resourceType: 'Service Fabric'
    clusterName: clusterName
  }
}

resource scaleSet0 'Microsoft.Compute/virtualMachineScaleSets@2024-03-01' = {
  name: nodeSettings[0].vmNodeTypeName
  location: location
  properties: {
    overprovision: overProvision
    upgradePolicy: {
      mode: 'Automatic'
    }
    virtualMachineProfile: {
      extensionProfile: {
        extensions: [
          {
            name: 'ServiceFabricNodeVmExt_vmNodeType0Name'
            properties: {
              type: 'ServiceFabricNode'
              autoUpgradeMinorVersion: true
              protectedSettings: {
                StorageAccountKey1: listKeys(supportLogStorageAccount.id, '2021-04-01').keys[0].value
                StorageAccountKey2: listKeys(supportLogStorageAccount.id, '2021-04-01').keys[1].value
              }
              publisher: 'Microsoft.Azure.ServiceFabric'
              settings: {
                clusterEndpoint: reference(clusterName).clusterEndpoint
                nodeTypeRef: nodeSettings[0].vmNodeTypeName
                dataPath: 'D:\\SvcFab'
                durabilityLevel: 'Bronze'
                nicPrefixOverride: subnetSettings[0].subnetPrefix
                certificate: {
                  thumbprint: certificateThumbprint
                  x509StoreName: certificateStoreValue
                }
              }
              typeHandlerVersion: '1.1'
              enableAutomaticUpgrade: true
            }
          }
        ]
      }
      networkProfile: {
        networkInterfaceConfigurations: [
          {
            name: '${nicName}-0'
            properties: {
              ipConfigurations: [
                {
                  name: '${nicName}-0'
                  properties: {
                    loadBalancerBackendAddressPools: [
                      {
                        id: resourceId(
                          'Microsoft.Network/loadBalancers/backendAddressPools',
                          'LB-${clusterName}-${nodeSettings[0].vmNodeTypeName}',
                          'LoadBalancerBEAddressPool'
                        )
                      }
                    ]
                    loadBalancerInboundNatPools: [
                      {
                        id: resourceId(
                          'Microsoft.Network/loadBalancers/inboundNatPools',
                          'LB-${clusterName}-${nodeSettings[0].vmNodeTypeName}',
                          'LoadBalancerBEAddressNatPool'
                        )
                      }
                    ]
                    subnet: {
                      id: resourceId(
                        'Microsoft.Network/virtualNetworks/subnets',
                        virtualNetworkName,
                        subnetSettings[0].subnetName
                      )
                    }
                  }
                }
              ]
              primary: true
            }
          }
        ]
      }
      osProfile: {
        adminPassword: adminPassword
        adminUsername: adminUsername
        computernamePrefix: nodeSettings[0].vmNodeTypeName
        secrets: [
          {
            sourceVault: {
              id: sourceVaultValue
            }
            vaultCertificates: [
              {
                certificateStore: certificateStoreValue
                certificateUrl: certificateUrlValue
              }
            ]
          }
        ]
      }
      storageProfile: {
        imageReference: {
          publisher: vmImagePublisher
          offer: vmImageOffer
          sku: vmImageSku
          version: vmImageVersion
        }
        osDisk: {
          caching: 'ReadWrite'
          createOption: 'FromImage'
          managedDisk: {
            storageAccountType: diskType
          }
        }
      }
    }
  }
  sku: {
    name: nodeSettings[0].vmNodeTypeSize
    capacity: nodeSettings[0].instanceCount
    tier: 'Standard'
  }
  tags: {
    resourceType: 'Service Fabric'
    clusterName: clusterName
  }
  dependsOn: [
    virtualNetwork
    loadBalancer0
  ]
}

resource loadBalancerPublicIp1 'Microsoft.Network/publicIPAddresses@2024-05-01' = {
  name: '${lbIPName}-1'
  location: location
  properties: {
    dnsSettings: {
      domainNameLabel: '${dnsName}-web'
    }
    publicIPAllocationMethod: 'Dynamic'
  }
  tags: {
    resourceType: 'Service Fabric'
    clusterName: clusterName
  }
}

resource loadBalancer1 'Microsoft.Network/loadBalancers@2024-05-01' = {
  name: 'LB-${clusterName}-${nodeSettings[1].vmNodeTypeName}'
  location: location
  properties: {
    frontendIPConfigurations: [
      {
        name: 'LoadBalancerIPConfig'
        properties: {
          publicIPAddress: {
            id: loadBalancerPublicIp1.id
          }
        }
      }
    ]
    backendAddressPools: [
      {
        name: 'LoadBalancerBEAddressPool'
        properties: {}
      }
    ]
    loadBalancingRules: [
      {
        name: 'LBRule'
        properties: {
          backendAddressPool: {
            id: resourceId(
              'Microsoft.Network/loadBalancers/backendAddressPools',
              'LB-${clusterName}-${nodeSettings[1].vmNodeTypeName}',
              'LoadBalancerBEAddressPool'
            )
          }
          backendPort: nodeSettings[1].fabricTcpGatewayPort
          enableFloatingIP: false
          frontendIPConfiguration: {
            id: resourceId(
              'Microsoft.Network/loadBalancers/frontendIPConfigurations',
              'LB-${clusterName}-${nodeSettings[1].vmNodeTypeName}',
              'LoadBalancerIPConfig'
            )
          }
          frontendPort: nodeSettings[1].fabricTcpGatewayPort
          idleTimeoutInMinutes: 5
          probe: {
            id: resourceId(
              'Microsoft.Network/loadBalancers/probes',
              'LB-${clusterName}-${nodeSettings[1].vmNodeTypeName}',
              'FabricGatewayProbe'
            )
          }
          protocol: 'Tcp'
        }
      }
      {
        name: 'LBHttpRule'
        properties: {
          backendAddressPool: {
            id: resourceId(
              'Microsoft.Network/loadBalancers/backendAddressPools',
              'LB-${clusterName}-${nodeSettings[1].vmNodeTypeName}',
              'LoadBalancerBEAddressPool'
            )
          }
          backendPort: nodeSettings[1].fabricHttpGatewayPort
          enableFloatingIP: false
          frontendIPConfiguration: {
            id: resourceId(
              'Microsoft.Network/loadBalancers/frontendIPConfigurations',
              'LB-${clusterName}-${nodeSettings[1].vmNodeTypeName}',
              'LoadBalancerIPConfig'
            )
          }
          frontendPort: nodeSettings[1].fabricHttpGatewayPort
          idleTimeoutInMinutes: 5
          probe: {
            id: resourceId(
              'Microsoft.Network/loadBalancers/probes',
              'LB-${clusterName}-${nodeSettings[1].vmNodeTypeName}',
              'FabricHttpGatewayProbe'
            )
          }
          protocol: 'Tcp'
        }
      }
      {
        name: 'AppPortLBRule1'
        properties: {
          backendAddressPool: {
            id: resourceId(
              'Microsoft.Network/loadBalancers/backendAddressPools',
              'LB-${clusterName}-${nodeSettings[1].vmNodeTypeName}',
              'LoadBalancerBEAddressPool'
            )
          }
          backendPort: loadBalancedAppPort1
          enableFloatingIP: false
          frontendIPConfiguration: {
            id: resourceId(
              'Microsoft.Network/loadBalancers/frontendIPConfigurations',
              'LB-${clusterName}-${nodeSettings[1].vmNodeTypeName}',
              'LoadBalancerIPConfig'
            )
          }
          frontendPort: loadBalancedAppPort1
          idleTimeoutInMinutes: 5
          probe: {
            id: resourceId(
              'Microsoft.Network/loadBalancers/probes',
              'LB-${clusterName}-${nodeSettings[1].vmNodeTypeName}',
              'AppPortProbe1'
            )
          }
          protocol: 'Tcp'
        }
      }
      {
        name: 'AppPortLBRule2'
        properties: {
          backendAddressPool: {
            id: resourceId(
              'Microsoft.Network/loadBalancers/backendAddressPools',
              'LB-${clusterName}-${nodeSettings[1].vmNodeTypeName}',
              'LoadBalancerBEAddressPool'
            )
          }
          backendPort: loadBalancedAppPort2
          enableFloatingIP: false
          frontendIPConfiguration: {
            id: resourceId(
              'Microsoft.Network/loadBalancers/frontendIPConfigurations',
              'LB-${clusterName}-${nodeSettings[1].vmNodeTypeName}',
              'LoadBalancerIPConfig'
            )
          }
          frontendPort: loadBalancedAppPort2
          idleTimeoutInMinutes: 5
          probe: {
            id: resourceId(
              'Microsoft.Network/loadBalancers/probes',
              'LB-${clusterName}-${nodeSettings[1].vmNodeTypeName}',
              'AppPortProbe2'
            )
          }
          protocol: 'Tcp'
        }
      }
    ]
    probes: [
      {
        name: 'FabricGatewayProbe'
        properties: {
          intervalInSeconds: 5
          numberOfProbes: 2
          port: nodeSettings[1].fabricTcpGatewayPort
          protocol: 'Tcp'
        }
      }
      {
        name: 'FabricHttpGatewayProbe'
        properties: {
          intervalInSeconds: 5
          numberOfProbes: 2
          port: nodeSettings[1].fabricHttpGatewayPort
          protocol: 'Tcp'
        }
      }
      {
        name: 'AppPortProbe1'
        properties: {
          intervalInSeconds: 5
          numberOfProbes: 2
          port: loadBalancedAppPort1
          protocol: 'Tcp'
        }
      }
      {
        name: 'AppPortProbe2'
        properties: {
          intervalInSeconds: 5
          numberOfProbes: 2
          port: loadBalancedAppPort2
          protocol: 'Tcp'
        }
      }
    ]
    inboundNatPools: [
      {
        name: 'LoadBalancerBEAddressNatPool'
        properties: {
          backendPort: 3389
          frontendIPConfiguration: {
            id: resourceId(
              'Microsoft.Network/loadBalancers/frontendIPConfigurations',
              'LB-${clusterName}-${nodeSettings[1].vmNodeTypeName}',
              'LoadBalancerIPConfig'
            )
          }
          frontendPortRangeEnd: 4500
          frontendPortRangeStart: 3389
          protocol: 'Tcp'
        }
      }
    ]
  }
  tags: {
    resourceType: 'Service Fabric'
    clusterName: clusterName
  }
}

resource networkSecurityGroup1 'Microsoft.Network/networkSecurityGroups@2024-05-01' = {
  name: 'nsg-${subnetSettings[1].subnetName}'
  location: location
  properties: {
    securityRules: [
      {
        name: 'allowSvcFabSMB'
        properties: {
          access: 'Allow'
          destinationAddressPrefix: '*'
          destinationPortRange: '445'
          direction: 'Inbound'
          priority: 3950
          protocol: '*'
          sourceAddressPrefix: 'VirtualNetwork'
          sourcePortRange: '*'
          description: 'allow SMB traffic within the net, used by fabric to move packages around'
        }
      }
      {
        name: 'allowSvcFabCluser'
        properties: {
          access: 'Allow'
          destinationAddressPrefix: '*'
          destinationPortRange: '1025-1027'
          direction: 'Inbound'
          priority: 3920
          protocol: '*'
          sourceAddressPrefix: 'VirtualNetwork'
          sourcePortRange: '*'
          description: 'allow ports within vnet that are used by the fabric to talk between nodes'
        }
      }
      {
        name: 'allowSvcFabEphemeral'
        properties: {
          access: 'Allow'
          destinationAddressPrefix: '*'
          destinationPortRange: '${nodeSettings[1].ephemeralStartPort}-${nodeSettings[1].ephemeralEndPort}'
          direction: 'Inbound'
          priority: 3930
          protocol: '*'
          sourceAddressPrefix: 'VirtualNetwork'
          sourcePortRange: '*'
          description: 'allow fabric ephemeral ports within the vnet'
        }
      }
      {
        name: 'allowSvcFabPortal'
        properties: {
          access: 'Allow'
          destinationAddressPrefix: '*'
          destinationPortRange: nodeSettings[1].fabricHttpGatewayPort
          direction: 'Inbound'
          priority: 3900
          protocol: '*'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          description: 'allow port used to access the fabric cluster web portal'
        }
      }
      {
        name: 'allowSvcFabClient'
        properties: {
          access: 'Allow'
          destinationAddressPrefix: '*'
          destinationPortRange: nodeSettings[1].fabricTcpGatewayPort
          direction: 'Inbound'
          priority: 3910
          protocol: '*'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          description: 'allow port used by the fabric client (includes powershell)'
        }
      }
      {
        name: 'allowSvcFabApplication'
        properties: {
          access: 'Allow'
          destinationAddressPrefix: '*'
          destinationPortRange: '${nodeSettings[1].applicationStartPort}-${nodeSettings[1].applicationEndPort}'
          direction: 'Inbound'
          priority: 3940
          protocol: '*'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          description: 'allow fabric application ports within the vnet'
        }
      }
      {
        name: 'blockAll'
        properties: {
          access: 'Deny'
          destinationAddressPrefix: '*'
          destinationPortRange: '*'
          direction: 'Inbound'
          priority: 4095
          protocol: '*'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          description: 'block all traffic except what we\'ve explicitly allowed'
        }
      }
      {
        name: 'allowVNetRDP'
        properties: {
          access: 'Allow'
          destinationAddressPrefix: '*'
          destinationPortRange: '3389-4500'
          direction: 'Inbound'
          priority: 3960
          protocol: '*'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          description: 'allow RDP within the net'
        }
      }
      {
        name: 'allowAppPort1'
        properties: {
          access: 'Allow'
          destinationAddressPrefix: '*'
          destinationPortRange: loadBalancedAppPort1
          direction: 'Inbound'
          priority: 2001
          protocol: '*'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          description: 'allow public application port 1'
        }
      }
      {
        name: 'allowAppPort2'
        properties: {
          access: 'Allow'
          destinationAddressPrefix: '*'
          destinationPortRange: loadBalancedAppPort2
          direction: 'Inbound'
          priority: 2002
          protocol: '*'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          description: 'allow public application port 2'
        }
      }
    ]
  }
  tags: {
    resourceType: 'Service Fabric'
    clusterName: clusterName
  }
}

resource scaleSet1 'Microsoft.Compute/virtualMachineScaleSets@2024-03-01' = {
  name: nodeSettings[1].vmNodeTypeName
  location: location
  properties: {
    overprovision: overProvision
    upgradePolicy: {
      mode: 'Automatic'
    }
    virtualMachineProfile: {
      extensionProfile: {
        extensions: [
          {
            name: 'ServiceFabricNodeVmExt_vmNodeType1Name'
            properties: {
              type: 'ServiceFabricNode'
              autoUpgradeMinorVersion: true
              protectedSettings: {
                StorageAccountKey1: listKeys(supportLogStorageAccount.id, '2021-04-01').keys[0].value
                StorageAccountKey2: listKeys(supportLogStorageAccount.id, '2021-04-01').keys[1].value
              }
              publisher: 'Microsoft.Azure.ServiceFabric'
              settings: {
                clusterEndpoint: reference(clusterName).clusterEndpoint
                nodeTypeRef: nodeSettings[1].vmNodeTypeName
                dataPath: 'D:\\SvcFab'
                durabilityLevel: 'Bronze'
                nicPrefixOverride: subnetSettings[1].subnetPrefix
                certificate: {
                  thumbprint: certificateThumbprint
                  x509StoreName: certificateStoreValue
                }
              }
              typeHandlerVersion: '1.1'
              enableAutomaticUpgrade: true
            }
          }
        ]
      }
      networkProfile: {
        networkInterfaceConfigurations: [
          {
            name: '${nicName}-1'
            properties: {
              ipConfigurations: [
                {
                  name: '${nicName}-1'
                  properties: {
                    loadBalancerBackendAddressPools: [
                      {
                        id: resourceId(
                          'Microsoft.Network/loadBalancers/backendAddressPools',
                          'LB-${clusterName}-${nodeSettings[1].vmNodeTypeName}',
                          'LoadBalancerBEAddressPool'
                        )
                      }
                    ]
                    loadBalancerInboundNatPools: [
                      {
                        id: resourceId(
                          'Microsoft.Network/loadBalancers/inboundNatPools',
                          'LB-${clusterName}-${nodeSettings[1].vmNodeTypeName}',
                          'LoadBalancerBEAddressNatPool'
                        )
                      }
                    ]
                    subnet: {
                      id: resourceId(
                        'Microsoft.Network/virtualNetworks/subnets',
                        virtualNetworkName,
                        subnetSettings[1].subnetName
                      )
                    }
                  }
                }
              ]
              primary: true
            }
          }
        ]
      }
      osProfile: {
        adminPassword: adminPassword
        adminUsername: adminUsername
        computernamePrefix: nodeSettings[1].vmNodeTypeName
        secrets: [
          {
            sourceVault: {
              id: sourceVaultValue
            }
            vaultCertificates: [
              {
                certificateStore: certificateStoreValue
                certificateUrl: certificateUrlValue
              }
            ]
          }
        ]
      }
      storageProfile: {
        imageReference: {
          publisher: vmImagePublisher
          offer: vmImageOffer
          sku: vmImageSku
          version: vmImageVersion
        }
        osDisk: {
          caching: 'ReadWrite'
          createOption: 'FromImage'
          managedDisk: {
            storageAccountType: diskType
          }
        }
      }
    }
  }
  sku: {
    name: nodeSettings[1].vmNodeTypeSize
    capacity: nodeSettings[1].instanceCount
    tier: 'Standard'
  }
  tags: {
    resourceType: 'Service Fabric'
    clusterName: clusterName
  }
  dependsOn: [
    virtualNetwork
    loadBalancer1
  ]
}

resource loadBalancerPublicIp2 'Microsoft.Network/publicIPAddresses@2024-05-01' = {
  name: '${lbIPName}-2'
  location: location
  properties: {
    dnsSettings: {
      domainNameLabel: '${dnsName}-backend'
    }
    publicIPAllocationMethod: 'Dynamic'
  }
  tags: {
    resourceType: 'Service Fabric'
    clusterName: clusterName
  }
}

resource loadBalancer2 'Microsoft.Network/loadBalancers@2024-05-01' = {
  name: 'LB-${clusterName}-${nodeSettings[2].vmNodeTypeName}'
  location: location
  properties: {
    frontendIPConfigurations: [
      {
        name: 'LoadBalancerIPConfig'
        properties: {
          publicIPAddress: {
            id: loadBalancerPublicIp2.id
          }
        }
      }
    ]
    backendAddressPools: [
      {
        name: 'LoadBalancerBEAddressPool'
        properties: {}
      }
    ]
    loadBalancingRules: [
      {
        name: 'LBRule'
        properties: {
          backendAddressPool: {
            id: resourceId(
              'Microsoft.Network/loadBalancers/backendAddressPools',
              'LB-${clusterName}-${nodeSettings[2].vmNodeTypeName}',
              'LoadBalancerBEAddressPool'
            )
          }
          backendPort: nodeSettings[2].fabricTcpGatewayPort
          enableFloatingIP: false
          frontendIPConfiguration: {
            id: resourceId(
              'Microsoft.Network/loadBalancers/frontendIPConfigurations',
              'LB-${clusterName}-${nodeSettings[2].vmNodeTypeName}',
              'LoadBalancerIPConfig'
            )
          }
          frontendPort: nodeSettings[2].fabricTcpGatewayPort
          idleTimeoutInMinutes: 5
          probe: {
            id: resourceId(
              'Microsoft.Network/loadBalancers/probes',
              'LB-${clusterName}-${nodeSettings[2].vmNodeTypeName}',
              'FabricGatewayProbe'
            )
          }
          protocol: 'Tcp'
        }
      }
      {
        name: 'LBHttpRule'
        properties: {
          backendAddressPool: {
            id: resourceId(
              'Microsoft.Network/loadBalancers/backendAddressPools',
              'LB-${clusterName}-${nodeSettings[2].vmNodeTypeName}',
              'LoadBalancerBEAddressPool'
            )
          }
          backendPort: nodeSettings[2].fabricHttpGatewayPort
          enableFloatingIP: false
          frontendIPConfiguration: {
            id: resourceId(
              'Microsoft.Network/loadBalancers/frontendIPConfigurations',
              'LB-${clusterName}-${nodeSettings[2].vmNodeTypeName}',
              'LoadBalancerIPConfig'
            )
          }
          frontendPort: nodeSettings[2].fabricHttpGatewayPort
          idleTimeoutInMinutes: 5
          probe: {
            id: resourceId(
              'Microsoft.Network/loadBalancers/probes',
              'LB-${clusterName}-${nodeSettings[2].vmNodeTypeName}',
              'FabricHttpGatewayProbe'
            )
          }
          protocol: 'Tcp'
        }
      }
      {
        name: 'AppPortLBRule1'
        properties: {
          backendAddressPool: {
            id: resourceId(
              'Microsoft.Network/loadBalancers/backendAddressPools',
              'LB-${clusterName}-${nodeSettings[2].vmNodeTypeName}',
              'LoadBalancerBEAddressPool'
            )
          }
          backendPort: loadBalancedAppPort1
          enableFloatingIP: false
          frontendIPConfiguration: {
            id: resourceId(
              'Microsoft.Network/loadBalancers/frontendIPConfigurations',
              'LB-${clusterName}-${nodeSettings[2].vmNodeTypeName}',
              'LoadBalancerIPConfig'
            )
          }
          frontendPort: loadBalancedAppPort1
          idleTimeoutInMinutes: 5
          probe: {
            id: resourceId(
              'Microsoft.Network/loadBalancers/probes',
              'LB-${clusterName}-${nodeSettings[2].vmNodeTypeName}',
              'AppPortProbe1'
            )
          }
          protocol: 'Tcp'
        }
      }
      {
        name: 'AppPortLBRule2'
        properties: {
          backendAddressPool: {
            id: resourceId(
              'Microsoft.Network/loadBalancers/backendAddressPools',
              'LB-${clusterName}-${nodeSettings[2].vmNodeTypeName}',
              'LoadBalancerBEAddressPool'
            )
          }
          backendPort: loadBalancedAppPort2
          enableFloatingIP: false
          frontendIPConfiguration: {
            id: resourceId(
              'Microsoft.Network/loadBalancers/frontendIPConfigurations',
              'LB-${clusterName}-${nodeSettings[2].vmNodeTypeName}',
              'LoadBalancerIPConfig'
            )
          }
          frontendPort: loadBalancedAppPort2
          idleTimeoutInMinutes: 5
          probe: {
            id: resourceId(
              'Microsoft.Network/loadBalancers/probes',
              'LB-${clusterName}-${nodeSettings[2].vmNodeTypeName}',
              'AppPortProbe2'
            )
          }
          protocol: 'Tcp'
        }
      }
    ]
    probes: [
      {
        name: 'FabricGatewayProbe'
        properties: {
          intervalInSeconds: 5
          numberOfProbes: 2
          port: nodeSettings[2].fabricTcpGatewayPort
          protocol: 'Tcp'
        }
      }
      {
        name: 'FabricHttpGatewayProbe'
        properties: {
          intervalInSeconds: 5
          numberOfProbes: 2
          port: nodeSettings[2].fabricHttpGatewayPort
          protocol: 'Tcp'
        }
      }
      {
        name: 'AppPortProbe1'
        properties: {
          intervalInSeconds: 5
          numberOfProbes: 2
          port: loadBalancedAppPort1
          protocol: 'Tcp'
        }
      }
      {
        name: 'AppPortProbe2'
        properties: {
          intervalInSeconds: 5
          numberOfProbes: 2
          port: loadBalancedAppPort2
          protocol: 'Tcp'
        }
      }
    ]
    inboundNatPools: [
      {
        name: 'LoadBalancerBEAddressNatPool'
        properties: {
          backendPort: 3389
          frontendIPConfiguration: {
            id: resourceId(
              'Microsoft.Network/loadBalancers/frontendIPConfigurations',
              'LB-${clusterName}-${nodeSettings[2].vmNodeTypeName}',
              'LoadBalancerIPConfig'
            )
          }
          frontendPortRangeEnd: 4500
          frontendPortRangeStart: 3389
          protocol: 'Tcp'
        }
      }
    ]
  }
  tags: {
    resourceType: 'Service Fabric'
    clusterName: clusterName
  }
}

resource networkSecurityGroup2 'Microsoft.Network/networkSecurityGroups@2024-05-01' = {
  name: 'nsg-${subnetSettings[2].subnetName}'
  location: location
  properties: {
    securityRules: [
      {
        name: 'allowSvcFabSMB'
        properties: {
          access: 'Allow'
          destinationAddressPrefix: '*'
          destinationPortRange: '445'
          direction: 'Inbound'
          priority: 3950
          protocol: '*'
          sourceAddressPrefix: 'VirtualNetwork'
          sourcePortRange: '*'
          description: 'allow SMB traffic within the net, used by fabric to move packages around'
        }
      }
      {
        name: 'allowSvcFabCluser'
        properties: {
          access: 'Allow'
          destinationAddressPrefix: '*'
          destinationPortRange: '1025-1027'
          direction: 'Inbound'
          priority: 3920
          protocol: '*'
          sourceAddressPrefix: 'VirtualNetwork'
          sourcePortRange: '*'
          description: 'allow ports within vnet that are used by the fabric to talk between nodes'
        }
      }
      {
        name: 'allowSvcFabEphemeral'
        properties: {
          access: 'Allow'
          destinationAddressPrefix: '*'
          destinationPortRange: '${nodeSettings[2].ephemeralStartPort}-${nodeSettings[2].ephemeralEndPort}'
          direction: 'Inbound'
          priority: 3930
          protocol: '*'
          sourceAddressPrefix: 'VirtualNetwork'
          sourcePortRange: '*'
          description: 'allow fabric ephemeral ports within the vnet'
        }
      }
      {
        name: 'allowSvcFabPortal'
        properties: {
          access: 'Allow'
          destinationAddressPrefix: '*'
          destinationPortRange: nodeSettings[2].fabricHttpGatewayPort
          direction: 'Inbound'
          priority: 3900
          protocol: '*'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          description: 'allow port used to access the fabric cluster web portal'
        }
      }
      {
        name: 'allowSvcFabClient'
        properties: {
          access: 'Allow'
          destinationAddressPrefix: '*'
          destinationPortRange: nodeSettings[2].fabricTcpGatewayPort
          direction: 'Inbound'
          priority: 3910
          protocol: '*'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          description: 'allow port used by the fabric client (includes powershell)'
        }
      }
      {
        name: 'allowSvcFabApplication'
        properties: {
          access: 'Allow'
          destinationAddressPrefix: '*'
          destinationPortRange: '${nodeSettings[2].applicationStartPort}-${nodeSettings[2].applicationEndPort}'
          direction: 'Inbound'
          priority: 3940
          protocol: '*'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          description: 'allow fabric application ports within the vnet'
        }
      }
      {
        name: 'blockAll'
        properties: {
          access: 'Deny'
          destinationAddressPrefix: '*'
          destinationPortRange: '*'
          direction: 'Inbound'
          priority: 4095
          protocol: '*'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          description: 'allow fabric application ports within the vnet'
        }
      }
      {
        name: 'allowVNetRDP'
        properties: {
          access: 'Allow'
          destinationAddressPrefix: '*'
          destinationPortRange: '3389-4500'
          direction: 'Inbound'
          priority: 3960
          protocol: '*'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          description: 'allow RDP within the net'
        }
      }
      {
        name: 'allowAppPort1'
        properties: {
          access: 'Allow'
          destinationAddressPrefix: '*'
          destinationPortRange: loadBalancedAppPort1
          direction: 'Inbound'
          priority: 2001
          protocol: '*'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          description: 'allow public application port 1'
        }
      }
      {
        name: 'allowAppPort2'
        properties: {
          access: 'Allow'
          destinationAddressPrefix: '*'
          destinationPortRange: loadBalancedAppPort2
          direction: 'Inbound'
          priority: 2002
          protocol: '*'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          description: 'allow public application port 2'
        }
      }
    ]
  }
  tags: {
    resourceType: 'Service Fabric'
    clusterName: clusterName
  }
}

resource scaleSet2 'Microsoft.Compute/virtualMachineScaleSets@2024-03-01' = {
  name: nodeSettings[2].vmNodeTypeName
  location: location
  properties: {
    overprovision: overProvision
    upgradePolicy: {
      mode: 'Automatic'
    }
    virtualMachineProfile: {
      extensionProfile: {
        extensions: [
          {
            name: 'ServiceFabricNodeVmExt_vmNodeType2Name'
            properties: {
              type: 'ServiceFabricNode'
              autoUpgradeMinorVersion: true
              protectedSettings: {
                StorageAccountKey1: listKeys(supportLogStorageAccount.id, '2021-04-01').keys[0].value
                StorageAccountKey2: listKeys(supportLogStorageAccount.id, '2021-04-01').keys[1].value
              }
              publisher: 'Microsoft.Azure.ServiceFabric'
              settings: {
                clusterEndpoint: reference(clusterName).clusterEndpoint
                nodeTypeRef: nodeSettings[2].vmNodeTypeName
                dataPath: 'D:\\SvcFab'
                durabilityLevel: 'Bronze'
                nicPrefixOverride: subnetSettings[2].subnetPrefix
                certificate: {
                  thumbprint: certificateThumbprint
                  x509StoreName: certificateStoreValue
                }
              }
              typeHandlerVersion: '1.1'
              enableAutomaticUpgrade: true
            }
          }
        ]
      }
      networkProfile: {
        networkInterfaceConfigurations: [
          {
            name: '${nicName}-2'
            properties: {
              ipConfigurations: [
                {
                  name: '${nicName}-2'
                  properties: {
                    loadBalancerBackendAddressPools: [
                      {
                        id: resourceId(
                          'Microsoft.Network/loadBalancers/backendAddressPools',
                          'LB-${clusterName}-${nodeSettings[2].vmNodeTypeName}',
                          'LoadBalancerBEAddressPool'
                        )
                      }
                    ]
                    loadBalancerInboundNatPools: [
                      {
                        id: resourceId(
                          'Microsoft.Network/loadBalancers/inboundNatPools',
                          'LB-${clusterName}-${nodeSettings[2].vmNodeTypeName}',
                          'LoadBalancerBEAddressNatPool'
                        )
                      }
                    ]
                    subnet: {
                      id: resourceId(
                        'Microsoft.Network/virtualNetworks/subnets',
                        virtualNetworkName,
                        subnetSettings[2].subnetName
                      )
                    }
                  }
                }
              ]
              primary: true
            }
          }
        ]
      }
      osProfile: {
        adminPassword: adminPassword
        adminUsername: adminUsername
        computernamePrefix: nodeSettings[2].vmNodeTypeName
        secrets: [
          {
            sourceVault: {
              id: sourceVaultValue
            }
            vaultCertificates: [
              {
                certificateStore: certificateStoreValue
                certificateUrl: certificateUrlValue
              }
            ]
          }
        ]
      }
      storageProfile: {
        imageReference: {
          publisher: vmImagePublisher
          offer: vmImageOffer
          sku: vmImageSku
          version: vmImageVersion
        }
        osDisk: {
          caching: 'ReadWrite'
          createOption: 'FromImage'
          managedDisk: {
            storageAccountType: diskType
          }
        }
      }
    }
  }
  sku: {
    name: nodeSettings[2].vmNodeTypeSize
    capacity: nodeSettings[2].instanceCount
    tier: 'Standard'
  }
  tags: {
    resourceType: 'Service Fabric'
    clusterName: clusterName
  }
  dependsOn: [
    virtualNetwork
    loadBalancer2
  ]
}

var clusterNodeTypes = [for item in nodeSettings: {
  name: item.vmNodeTypeName
  applicationPorts: {
    endPort: item.applicationEndPort
    startPort: item.applicationStartPort
  }
  clientConnectionEndpointPort: item.fabricTcpGatewayPort
  durabilityLevel: 'Bronze'
  ephemeralPorts: {
    endPort: item.ephemeralEndPort
    startPort: item.ephemeralStartPort
  }
  httpGatewayEndpointPort: item.fabricHttpGatewayPort
  isPrimary: true
  vmInstanceCount: nodeSettings[0].instanceCount
}]

resource cluster 'Microsoft.ServiceFabric/clusters@2023-11-01-preview' = {
  name: clusterName
  location: location
  properties: {
    certificate: {
      thumbprint: certificateThumbprint
      x509StoreName: certificateStoreValue
    }
    clusterState: 'Default'
    diagnosticsStorageAccountConfig: {
      blobEndpoint: reference(supportLogStorageAccount.id, '2021-04-01').primaryEndpoints.blob
      protectedAccountKeyName: 'StorageAccountKey1'
      queueEndpoint: reference(supportLogStorageAccount.id, '2021-04-01').primaryEndpoints.queue
      storageAccountName: supportLogStorageAccountName
      tableEndpoint: reference(supportLogStorageAccount.id, '2021-04-01').primaryEndpoints.table
    }
    fabricSettings: [
      {
        parameters: [
          {
            name: 'ClusterProtectionLevel'
            value: clusterProtectionLevel
          }
        ]
        name: 'Security'
      }
    ]
    managementEndpoint: 'https://${reference(lbIPNameUrl).dnsSettings.fqdn}:${nodeSettings[0].fabricHttpGatewayPort}'
    nodeTypes: clusterNodeTypes
    provisioningState: 'Default'
    reliabilityLevel: 'Silver'
    upgradeMode: 'Automatic'
    vmImage: 'Windows'
  }
  tags: {
    resourceType: 'Service Fabric'
    clusterName: clusterName
  }
}

output clusterProperties object = reference(clusterName)
