@description('User name for the Virtual Machine.')
param adminUsername string = 'azureuser'

@description('SSH rsa public key file as a string.')
param sshKeyData string

@description('Name of the VM')
param vmName string = 'multinicvm'

@description('Size of the VM')
param vmSize string = 'Standard_D2_v3'

@description('The Ubuntu version for the VM. This will pick a fully patched image of this given Ubuntu version. Allowed values: 12.04.5-LTS, 14.04.4-LTS, 15.10, 18.04-LTS.')
@allowed([
  '12.04.5-LTS'
  '14.04.4-LTS'
  '15.10'
  '18.04-LTS'
])
param ubuntuOSVersion string = '18.04-LTS'

@description('description')
param location string = resourceGroup().location

var storageAccountName = '${uniqueString(resourceGroup().id)}samultinic'
var storageAccountType = 'Standard_LRS'
var imagePublisher = 'Canonical'
var imageOffer = 'UbuntuServer'
var sshKeyPath = '/home/${adminUsername}/.ssh/authorized_keys'
var nic1Name = 'nic1'
var nic2Name = 'nic2'
var vnetName = 'vnet'
var vnetId = vnet.id
var addressPrefix = '10.0.0.0/16'
var subnet1Name = 'Frontend'
var subnet1Id = resourceId('Microsoft.Network/virtualNetworks/subnets', vnetName, subnet1Name)
var subnet1Prefix = '10.0.1.0/24'
var subnet1PrivateAddress = '10.0.1.5'
var subnet2Name = 'Web'
var subnet2Id = resourceId('Microsoft.Network/virtualNetworks/subnets', vnetName, subnet2Name)
var subnet2Prefix = '10.0.2.0/24'
var subnet2PrivateAddress = '10.0.2.5'
var publicIPAddressName = '${uniqueString(resourceGroup().id)}PublicIp'
var publicIPAddressType = 'Dynamic'
var publicIPAddressId = publicIPAddress.id
var networkSecurityGroupName = 'default-NSG'

resource storageAccount 'Microsoft.Storage/storageAccounts@2019-06-01' = {
  location: location
  name: storageAccountName
  sku: {
    name: storageAccountType
  }
  kind: 'StorageV2'
}

resource networkSecurityGroup 'Microsoft.Network/networkSecurityGroups@2020-05-01' = {
  name: networkSecurityGroupName
  location: location
  properties: {
    securityRules: [
      {
        name: 'default-allow-22'
        properties: {
          priority: 1000
          access: 'Allow'
          direction: 'Inbound'
          destinationPortRange: '22'
          protocol: 'Tcp'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
        }
      }
    ]
  }
}

resource vnet 'Microsoft.Network/virtualNetworks@2020-05-01' = {
  location: location
  name: vnetName
  properties: {
    addressSpace: {
      addressPrefixes: [
        addressPrefix
      ]
    }
    subnets: [
      {
        name: subnet1Name
        properties: {
          addressPrefix: subnet1Prefix
          networkSecurityGroup: {
            id: networkSecurityGroup.id
          }
        }
      }
      {
        name: subnet2Name
        properties: {
          addressPrefix: subnet2Prefix
          networkSecurityGroup: {
            id: networkSecurityGroup.id
          }
        }
      }
    ]
  }
}

resource publicIPAddress 'Microsoft.Network/publicIPAddresses@2020-05-01' = {
  location: location
  name: publicIPAddressName
  properties: {
    dnsSettings: {
      domainNameLabel: vmName
    }
    idleTimeoutInMinutes: 30
    publicIPAllocationMethod: publicIPAddressType
  }
}

resource nic1 'Microsoft.Network/networkInterfaces@2020-05-01' = {
  location: location
  name: nic1Name
  properties: {
    ipConfigurations: [
      {
        name: 'ipconfig1'
        properties: {
          privateIPAddress: subnet1PrivateAddress
          privateIPAllocationMethod: 'Static'
          PublicIpAddress: {
            Id: publicIPAddressId
          }
          subnet: {
            id: subnet1Id
          }
        }
      }
    ]
  }
  dependsOn: [
    vnet
    publicIPAddress
  ]
}

resource nic2 'Microsoft.Network/networkInterfaces@2020-05-01' = {
  location: location
  name: nic2Name
  properties: {
    ipConfigurations: [
      {
        name: 'ipconfig2'
        properties: {
          privateIPAddress: subnet2PrivateAddress
          privateIPAllocationMethod: 'Static'
          subnet: {
            id: subnet2Id
          }
        }
      }
    ]
  }
  dependsOn: [
    vnet
  ]
}

resource vm 'Microsoft.Compute/virtualMachines@2020-06-01' = {
  location: location
  name: vmName
  properties: {
    diagnosticsProfile: {
      bootDiagnostics: {
        enabled: true
        storageUri: reference(storageAccount.id, '2019-06-01').primaryEndpoints.blob
      }
    }
    hardwareProfile: {
      vmSize: vmSize
    }
    networkProfile: {
      networkInterfaces: [
        {
          id: nic1.id
          properties: {
            primary: true
          }
        }
        {
          id: nic2.id
          properties: {
            primary: false
          }
        }
      ]
    }
    osProfile: {
      computerName: vmName
      adminUsername: adminUsername
      linuxConfiguration: {
        disablePasswordAuthentication: true
        ssh: {
          publicKeys: [
            {
              path: sshKeyPath
              keyData: sshKeyData
            }
          ]
        }
      }
    }
    storageProfile: {
      imageReference: {
        publisher: imagePublisher
        offer: imageOffer
        sku: ubuntuOSVersion
        version: 'latest'
      }
      osDisk: {
        createOption: 'FromImage'
      }
    }
  }
}

output sshCommand string = 'ssh ${adminUsername}@${vmName}.${location}.cloudapp.azure.com'
