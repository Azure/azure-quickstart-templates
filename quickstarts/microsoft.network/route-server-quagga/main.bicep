@description('azure region where is deployed the vnet1')
param location string = resourceGroup().location

@description('VM Admin username')
param adminUsername string

@description('VM Admin password')
@secure()
param adminPassword string

@description('Virtual Network name')
param vnetName string = 'vnet1'

@description('Virtual Network address space')
param addressSpace1Prefix string = '10.1.0.0/16'

@description('subnet for hosting the Route Server. RouteServerSubnet is fixed name and it can\'t be changed.')
param subnet1Name string = 'RouteServerSubnet'

@description('address prefix assigned to the subnet1')
param subnet1Prefix string = '10.1.1.0/24'

@description('name of the subnet2')
param subnet2Name string = 'subnet2'

@description('address prefix assigned to the subnet2')
param subnet2Prefix string = '10.1.2.0/24'

@description('name of the subnet3')
param subnet3Name string = 'subnet3'

@description('address prefix assigned to the subnet3')
param subnet3Prefix string = '10.1.3.0/24'

@description('name of the subnet4')
param subnet4Name string = 'subnet4'

@description('address prefix assigned to the subnet4')
param subnet4Prefix string = '10.1.4.0/24'

@description('address prefix assigned to the GatewaySubnet')
param gatewaysubnetPrefix string = '10.1.5.0/24'

@description('Route Server name')
param routeServerName string = 'routesrv1'

@description('private IP address of the VM running Quagga. it is the BGP remote peer of Route Server. The value is referenced in the quaggadeploy.sh script')
param peering1IP string = '10.1.4.10'

@description('ASN assigned to Quagga. The value is referenced in the script quaggadeploy.sh')
param peering1ASN int = 65001

@description('Route Server BGP connection name to establish the peer with Quagga')
param rsBGPconnectionName string = 'bgp-conn1'

@description('Route Server configuration name')
param vHubIPconfigName string = 'ipconfig1'

@description('Virtual Machine name')
param vmName string = 'vm1'

@description('private IP of the VM. This IP has to match with the IP specified in the quaggadeploy.sh bash script')
param vmPrivIP string = '10.1.4.10'

@description('VM Size')
param vmSize string = 'Standard_B2s'

@description('name of the network security group applied to the subnets')
param nsgName string = 'nsg1'

@description('The base URI where artifacts required by this template are located. For example, if stored on a public GitHub repo, you\'d use the following URI: https://raw.githubusercontent.com/Azure/azure-quickstart-templates/master/quickstarts/microsoft.network/route-server-quagga/')
param _artifactsLocation string = deployment().properties.templateLink.uri

@description('The sasToken required to access _artifactsLocation.  If your artifacts are stored on a public repo or public storage account you can leave this blank.')
@secure()
param _artifactsLocationSasToken string = ''

var locationVar = location
var vnetnameVar = vnetName
var addressspace1prefixVar = addressSpace1Prefix
var subnet1nameVar = subnet1Name
var subnet1prefixVar = subnet1Prefix
var subnet2nameVar = subnet2Name
var subnet2prefixVar = subnet2Prefix
var subnet3nameVar = subnet3Name
var subnet3prefixVar = subnet3Prefix
var subnet4nameVar = subnet4Name
var subnet4prefixVar = subnet4Prefix
var gatewaysubnetprefixVar = gatewaysubnetPrefix
var rsName = routeServerName
var peering1ipVar = peering1IP
var peering1asnVar = peering1ASN
var rsbgpconnectionnameVar = rsBGPconnectionName
var subnetRs1Id = resourceId('Microsoft.Network/virtualNetworks/subnets', vnetnameVar, 'RouteServerSubnet')
var vhubipconfignameVar = vHubIPconfigName
var bgpConnectionName = '${rsName}/${rsbgpconnectionnameVar}'
var rsPubIPName = '${rsName}-pubIP'
var vmnameVar = vmName
var nicName = '${vmnameVar}-nic'
var vmPubIPName = '${vmnameVar}-pubIP'
var vmprivipVar = vmPrivIP
var imageReference = {
  publisher: 'canonical'
  offer: '0001-com-ubuntu-server-focal'
  sku: '20_04-lts'
  version: 'latest'
}
var vmsizeVar = vmSize
var nsgnameVar = nsgName
var scriptFolder = 'scripts'
var customScriptFilePath = uri(_artifactsLocation, '${scriptFolder}/quaggadeploy.sh${_artifactsLocationSasToken}')

resource nsg 'Microsoft.Network/networkSecurityGroups@2021-03-01' = {
  name: nsgnameVar
  location: locationVar
  properties: {
    securityRules: [
      {
        name: 'SSH-rule'
        properties: {
          description: 'allow SSH'
          protocol: 'Tcp'
          sourcePortRange: '*'
          destinationPortRange: '22'
          sourceAddressPrefix: '*'
          destinationAddressPrefix: 'VirtualNetwork'
          access: 'Allow'
          priority: 100
          direction: 'Inbound'
        }
      }
    ]
  }
}

resource vnet 'Microsoft.Network/virtualNetworks@2021-03-01' = {
  name: vnetnameVar
  location: locationVar
  properties: {
    addressSpace: {
      addressPrefixes: [
        addressspace1prefixVar
      ]
    }
    subnets: [
      {
        name: subnet1nameVar
        properties: {
          addressPrefix: subnet1prefixVar
        }
      }
      {
        name: subnet2nameVar
        properties: {
          addressPrefix: subnet2prefixVar
          networkSecurityGroup: {
            id: nsg.id
          }
        }
      }
      {
        name: subnet3nameVar
        properties: {
          addressPrefix: subnet3prefixVar
          networkSecurityGroup: {
            id: nsg.id
          }
        }
      }
      {
        name: subnet4nameVar
        properties: {
          addressPrefix: subnet4prefixVar
          networkSecurityGroup: {
            id: nsg.id
          }
        }
      }
      {
        name: 'GatewaySubnet'
        properties: {
          addressPrefix: gatewaysubnetprefixVar
        }
      }
    ]
  }
}

resource rs 'Microsoft.Network/virtualHubs@2021-03-01' = {
  name: rsName
  location: locationVar
  properties: {
    sku: 'Standard'
    allowBranchToBranchTraffic: true
  }
  dependsOn: [
    vnet
  ]
}

resource rsPubIP 'Microsoft.Network/publicIPAddresses@2021-03-01' = {
  name: rsPubIPName
  location: locationVar
  sku: {
    name: 'Standard'
  }
  properties: {
    publicIPAllocationMethod: 'Static'
  }
}

resource ipConfigurations 'Microsoft.Network/virtualHubs/ipConfigurations@2021-03-01' = {
  parent: rs
  name: '${vhubipconfignameVar}'
  properties: {
    privateIPAllocationMethod: 'Dynamic'
    subnet: {
      id: subnetRs1Id
    }
    publicIPAddress: {
      id: rsPubIP.id
    }
  }
}

resource bgpConnection 'Microsoft.Network/virtualHubs/bgpConnections@2021-03-01' = {
  name: bgpConnectionName
  properties: {
    peerIp: peering1ipVar
    peerAsn: peering1asnVar
  }
  dependsOn: [
    ipConfigurations
  ]
}

resource vmPubIP 'Microsoft.Network/publicIPAddresses@2021-03-01' = {
  name: vmPubIPName
  location: locationVar
  sku: {
    name: 'Basic'
  }
  properties: {
    publicIPAllocationMethod: 'Dynamic'
  }
}

resource nic 'Microsoft.Network/networkInterfaces@2021-03-01' = {
  name: nicName
  location: locationVar
  properties: {
    ipConfigurations: [
      {
        name: 'ipconf-nic0'
        properties: {
          privateIPAllocationMethod: 'Static'
          privateIPAddress: vmprivipVar
          publicIPAddress: {
            id: vmPubIP.id
          }
          subnet: {
            id: resourceId('Microsoft.Network/virtualNetworks/subnets', vnetnameVar, subnet4nameVar)
          }
        }
      }
    ]
    enableIPForwarding: true
  }
  dependsOn: [
    vnet
  ]
}

resource vm 'Microsoft.Compute/virtualMachines@2021-07-01' = {
  name: vmnameVar
  location: locationVar
  properties: {
    hardwareProfile: {
      vmSize: vmsizeVar
    }
    osProfile: {
      computerName: vmnameVar
      adminUsername: adminUsername
      adminPassword: adminPassword
    }
    storageProfile: {
      imageReference: {
        publisher: imageReference.publisher
        offer: imageReference.offer
        sku: imageReference.sku
        version: imageReference.version
      }
      osDisk: {
        name: '${vmnameVar}-OSdisk'
        caching: 'ReadWrite'
        createOption: 'FromImage'
      }
    }
    networkProfile: {
      networkInterfaces: [
        {
          properties: {
            primary: true
          }
          id: nic.id
        }
      ]
    }
  }
}

resource extension 'Microsoft.Compute/virtualMachines/extensions@2021-07-01' = {
  parent: vm
  name: 'installQuagga'
  location: locationVar
  properties: {
    publisher: 'Microsoft.Azure.Extensions'
    type: 'CustomScript'
    typeHandlerVersion: '2.0'
    autoUpgradeMinorVersion: true
    settings: {
      fileUris: [
        customScriptFilePath
      ]
      commandToExecute: 'sh quaggadeploy.sh'
    }
  }
}
