@description('The prefix of the HDInsight cluster name.')
param clusterNamePrefix string

@description('These credentials can be used to submit jobs to the cluster and to log into cluster dashboards.')
param clusterLoginUserName string

@description('The password must be at least 10 characters in length and must contain at least one digit, one upper case letter, one lower case letter, and one non-alphanumeric character except (single-quote, double-quote, backslash, right-bracket, full-stop). Also, the password must not contain 3 consecutive characters from the cluster username or SSH username.')
@minLength(10)
@secure()
param clusterLoginPassword string

@description('These credentials can be used to remotely access the cluster.')
param sshUserName string

@description('SSH password must be 6-72 characters long and must contain at least one digit, one upper case letter, and one lower case letter.  It must not contain any 3 consecutive characters from the cluster login name')
@minLength(6)
@maxLength(72)
@secure()
param sshPassword string

@description('Location for all resources.')
param location string = resourceGroup().location

@description('This is the headnode Azure Virtual Machine size, and will affect the cost. If you don\'t know, just leave the default value.')
@allowed([
  'Standard_A4_v2'
  'Standard_A8_v2'
  'Standard_E2_v3'
  'Standard_E4_v3'
  'Standard_E8_v3'
  'Standard_E16_v3'
  'Standard_E20_v3'
  'Standard_E32_v3'
  'Standard_E48_v3'
])
param HeadNodeVirtualMachineSize string = 'Standard_E4_v3'

@description('This is the workerdnode Azure Virtual Machine size, and will affect the cost. If you don\'t know, just leave the default value.')
@allowed([
  'Standard_A4_v2'
  'Standard_A8_v2'
  'Standard_E2_v3'
  'Standard_E4_v3'
  'Standard_E8_v3'
  'Standard_E16_v3'
  'Standard_E20_v3'
  'Standard_E32_v3'
  'Standard_E48_v3'
])
param WorkerNodeVirtualMachineSize string = 'Standard_E4_v3'

@description('This is the Zookeepernode Azure Virtual Machine size, and will affect the cost. If you don\'t know, just leave the default value.')
@allowed([
  'Standard_A4_v2'
  'Standard_A8_v2'
  'Standard_E2_v3'
  'Standard_E4_v3'
  'Standard_E8_v3'
  'Standard_E16_v3'
  'Standard_E20_v3'
  'Standard_E32_v3'
  'Standard_E48_v3'
])
param ZookeeperNodeVirtualMachineSize string = 'Standard_E4_v3'

var clusterNode1 = {
  name: '${clusterNamePrefix}1'
  defaultStorageAccount: {
    name: uniqueString(resourceGroup().id)
    type: 'Standard_LRS'
  }
}
var clusterNode2 = {
  name: '${clusterNamePrefix}2'
  defaultStorageAccount: {
    name: uniqueString(resourceGroup().id, deployment().name)
    type: 'Standard_LRS'
  }
}
var vNet1 = {
  name: '${clusterNamePrefix}-vnet1'
  addressSpacePrefix: '10.1.0.0/16'
  subnetName: 'subnet1'
  subnetPrefix: '10.1.0.0/24'
  peeringName: '${clusterNamePrefix}-vnet1/PeeringToVNet2'
}
var vNet2 = {
  name: '${clusterNamePrefix}-vnet2'
  addressSpacePrefix: '10.2.0.0/16'
  subnetName: 'subnet1'
  subnetPrefix: '10.2.0.0/24'
  peeringName: '${clusterNamePrefix}-vnet2/PeeringToVNet1'
}

resource primaryVirtualNetwork 'Microsoft.Network/virtualNetworks@2020-07-01' = {
  name: vNet1.name
  location: location
  properties: {
    addressSpace: {
      addressPrefixes: [
        vNet1.addressSpacePrefix
      ]
    }
    subnets: [
      {
        name: vNet1.subnetName
        properties: {
          addressPrefix: vNet1.subnetPrefix
        }
      }
    ]
  }
}

resource secondaryVirtualNetwork 'Microsoft.Network/virtualNetworks@2020-07-01' = {
  name: vNet2.name
  location: location
  properties: {
    addressSpace: {
      addressPrefixes: [
        vNet2.addressSpacePrefix
      ]
    }
    subnets: [
      {
        name: vNet2.subnetName
        properties: {
          addressPrefix: vNet2.subnetPrefix
        }
      }
    ]
  }
}

resource primaryPeering 'Microsoft.Network/virtualNetworks/virtualNetworkPeerings@2020-07-01' = {
  name: vNet1.peeringName
  location: location
  properties: {
    allowVirtualNetworkAccess: true
    allowForwardedTraffic: false
    allowGatewayTransit: false
    useRemoteGateways: false
    remoteVirtualNetwork: {
      id: secondaryVirtualNetwork.id
    }
  }
  dependsOn: [
    primaryVirtualNetwork
  ]
}

resource secondaryPeering 'Microsoft.Network/virtualNetworks/virtualNetworkPeerings@2020-07-01' = {
  name: vNet2.peeringName
  location: location
  properties: {
    allowVirtualNetworkAccess: true
    allowForwardedTraffic: false
    allowGatewayTransit: false
    useRemoteGateways: false
    remoteVirtualNetwork: {
      id: primaryVirtualNetwork.id
    }
  }
  dependsOn: [
    secondaryVirtualNetwork
  ]
}

resource primaryStorageAccount 'Microsoft.Storage/storageAccounts@2019-06-01' = {
  name: clusterNode1.defaultStorageAccount.name
  location: location
  sku: {
    name: clusterNode1.defaultStorageAccount.type
  }
  kind: 'Storage'
  properties: {}
}

resource primaryCluster 'Microsoft.HDInsight/clusters@2018-06-01-preview' = {
  name: clusterNode1.name
  location: location
  properties: {
    clusterVersion: '4.0'
    osType: 'Linux'
    clusterDefinition: {
      kind: 'hbase'
      configurations: {
        gateway: {
          'restAuthCredential.isEnabled': true
          'restAuthCredential.username': clusterLoginUserName
          'restAuthCredential.password': clusterLoginPassword
        }
      }
    }
    storageProfile: {
      storageaccounts: [
        {
          name: replace(
            replace(
              reference(primaryStorageAccount.id, '2019-06-01').primaryEndpoints.blob,
              'https://',
              ''
            ),
            '/',
            ''
          )
          isDefault: true
          container: clusterNode1.name
          key: listKeys(primaryStorageAccount.id, '2019-06-01').keys[0].value
        }
      ]
    }
    computeProfile: {
      roles: [
        {
          name: 'headnode'
          targetInstanceCount: 2
          hardwareProfile: {
            vmSize: HeadNodeVirtualMachineSize
          }
          osProfile: {
            linuxOperatingSystemProfile: {
              username: sshUserName
              password: sshPassword
            }
          }
          virtualNetworkProfile: {
            id: primaryVirtualNetwork.id
            subnet: resourceId('Microsoft.Network/virtualNetworks/subnets', vNet1.name, vNet1.subnetName)
          }
        }
        {
          name: 'workernode'
          targetInstanceCount: 2
          hardwareProfile: {
            vmSize: WorkerNodeVirtualMachineSize
          }
          osProfile: {
            linuxOperatingSystemProfile: {
              username: sshUserName
              password: sshPassword
            }
          }
          virtualNetworkProfile: {
            id: primaryVirtualNetwork.id
            subnet: resourceId('Microsoft.Network/virtualNetworks/subnets', vNet1.name, vNet1.subnetName)
          }
        }
        {
          name: 'zookeepernode'
          targetInstanceCount: 3
          hardwareProfile: {
            vmSize: ZookeeperNodeVirtualMachineSize
          }
          osProfile: {
            linuxOperatingSystemProfile: {
              username: sshUserName
              password: sshPassword
            }
          }
          virtualNetworkProfile: {
            id: primaryVirtualNetwork.id
            subnet: resourceId('Microsoft.Network/virtualNetworks/subnets', vNet1.name, vNet1.subnetName)
          }
        }
      ]
    }
  }
}

resource secondaryStorageAccount 'Microsoft.Storage/storageAccounts@2019-06-01' = {
  name: clusterNode2.defaultStorageAccount.name
  location: location
  sku: {
    name: clusterNode2.defaultStorageAccount.type
  }
  kind: 'Storage'
  properties: {}
}

resource secondaryCluster 'Microsoft.HDInsight/clusters@2018-06-01-preview' = {
  name: clusterNode2.name
  location: location
  properties: {
    clusterVersion: '4.0'
    osType: 'Linux'
    clusterDefinition: {
      kind: 'hbase'
      configurations: {
        gateway: {
          'restAuthCredential.isEnabled': true
          'restAuthCredential.username': clusterLoginUserName
          'restAuthCredential.password': clusterLoginPassword
        }
      }
    }
    storageProfile: {
      storageaccounts: [
        {
          name: replace(
            replace(
              reference(secondaryStorageAccount.id, '2019-06-01').primaryEndpoints.blob,
              'https://',
              ''
            ),
            '/',
            ''
          )
          isDefault: true
          container: clusterNode2.name
          key: listKeys(secondaryStorageAccount.id, '2019-06-01').keys[0].value
        }
      ]
    }
    computeProfile: {
      roles: [
        {
          name: 'headnode'
          targetInstanceCount: 2
          hardwareProfile: {
            vmSize: HeadNodeVirtualMachineSize
          }
          osProfile: {
            linuxOperatingSystemProfile: {
              username: sshUserName
              password: sshPassword
            }
          }
          virtualNetworkProfile: {
            id: secondaryVirtualNetwork.id
            subnet: resourceId('Microsoft.Network/virtualNetworks/subnets', vNet2.name, vNet2.subnetName)
          }
        }
        {
          name: 'workernode'
          targetInstanceCount: 2
          hardwareProfile: {
            vmSize: WorkerNodeVirtualMachineSize
          }
          osProfile: {
            linuxOperatingSystemProfile: {
              username: sshUserName
              password: sshPassword
            }
          }
          virtualNetworkProfile: {
            id: secondaryVirtualNetwork.id
            subnet: resourceId('Microsoft.Network/virtualNetworks/subnets', vNet2.name, vNet2.subnetName)
          }
        }
        {
          name: 'zookeepernode'
          targetInstanceCount: 3
          hardwareProfile: {
            vmSize: ZookeeperNodeVirtualMachineSize
          }
          osProfile: {
            linuxOperatingSystemProfile: {
              username: sshUserName
              password: sshPassword
            }
          }
          virtualNetworkProfile: {
            id: secondaryVirtualNetwork.id
            subnet: resourceId('Microsoft.Network/virtualNetworks/subnets', vNet2.name, vNet2.subnetName)
          }
        }
      ]
    }
  }
}

output vnet1 object = reference(resourceId('Microsoft.Network/virtualNetworks', vNet1.name))
output vnet2 object = reference(resourceId('Microsoft.Network/virtualNetworks', vNet2.name))
output cluster1 object = reference(resourceId('Microsoft.HDInsight/clusters', clusterNode1.name))
output cluster2 object = reference(resourceId('Microsoft.HDInsight/clusters', clusterNode2.name))
