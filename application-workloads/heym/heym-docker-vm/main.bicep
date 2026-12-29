@description('Location for all resources.')
param location string = resourceGroup().location

@description('Name of the virtual machine. It is also the prefix for the related network resources.')
@minLength(1)
@maxLength(50)
param vmName string = 'heym-core'

@description('Size of the virtual machine. Choose an x64 size that supports Generation 2 images, with at least 2 vCPUs and 4 GiB of memory. 8 GiB is recommended.')
param vmSize string = 'Standard_D2as_v6'

@description('Size of the operating system disk in GiB. It also stores the Heym database and files.')
@minValue(32)
@maxValue(4095)
param osDiskSizeGB int = 32

@description('Administrator username for the virtual machine.')
param adminUsername string

@description('SSH public key for the virtual machine administrator. Password sign-in is disabled.')
param adminSshPublicKey string

@description('Public IPv4 address or CIDR range that may connect over SSH, for example your own address followed by /32. Leave empty to block all inbound SSH. Values that match every address are ignored.')
param allowedSshSourceAddressPrefix string = ''

@description('Email address of the first Heym administrator. You create the account and its password over SSH after the deployment.')
param heymAdminEmail string

@description('Heym Core release to install. Use latest for the newest stable release, or a published version such as 1.2.3.')
param heymVersion string = 'latest'

var networkSecurityGroupName = '${vmName}-nsg'
var virtualNetworkName = '${vmName}-vnet'
var publicIPAddressName = '${vmName}-ip'
var networkInterfaceName = '${vmName}-nic'
var subnetName = 'default'
var unrestrictedSources = [
  '*'
  'any'
  'internet'
  '0.0.0.0'
  '0.0.0.0/0'
  '::/0'
]
var allowSsh = !empty(allowedSshSourceAddressPrefix) && !contains(unrestrictedSources, toLower(allowedSshSourceAddressPrefix))
var bootstrapScript = replace(
  replace(loadTextContent('scripts/bootstrap.sh'), '__HEYM_VERSION_BASE64__', base64(heymVersion)),
  '__HEYM_ADMIN_EMAIL_BASE64__',
  base64(heymAdminEmail)
)

resource networkSecurityGroup 'Microsoft.Network/networkSecurityGroups@2024-05-01' = {
  name: networkSecurityGroupName
  location: location
  properties: {
    securityRules: allowSsh
      ? [
          {
            name: 'AllowSshFromOperator'
            properties: {
              priority: 1000
              protocol: 'Tcp'
              access: 'Allow'
              direction: 'Inbound'
              sourceAddressPrefix: allowedSshSourceAddressPrefix
              sourcePortRange: '*'
              destinationAddressPrefix: '*'
              destinationPortRange: '22'
            }
          }
        ]
      : []
  }
}

resource virtualNetwork 'Microsoft.Network/virtualNetworks@2024-05-01' = {
  name: virtualNetworkName
  location: location
  properties: {
    addressSpace: {
      addressPrefixes: [
        '10.0.0.0/24'
      ]
    }
    subnets: [
      {
        name: subnetName
        properties: {
          addressPrefix: '10.0.0.0/27'
          defaultOutboundAccess: false
          networkSecurityGroup: {
            id: networkSecurityGroup.id
          }
        }
      }
    ]
  }
}

resource publicIPAddress 'Microsoft.Network/publicIPAddresses@2024-05-01' = {
  name: publicIPAddressName
  location: location
  sku: {
    name: 'Standard'
  }
  properties: {
    publicIPAllocationMethod: 'Static'
    publicIPAddressVersion: 'IPv4'
  }
}

resource networkInterface 'Microsoft.Network/networkInterfaces@2024-05-01' = {
  name: networkInterfaceName
  location: location
  properties: {
    ipConfigurations: [
      {
        name: 'ipconfig'
        properties: {
          privateIPAllocationMethod: 'Dynamic'
          publicIPAddress: {
            id: publicIPAddress.id
            properties: {
              deleteOption: 'Delete'
            }
          }
          subnet: {
            id: virtualNetwork.properties.subnets[0].id
          }
        }
      }
    ]
  }
}

resource vm 'Microsoft.Compute/virtualMachines@2024-07-01' = {
  name: vmName
  location: location
  properties: {
    hardwareProfile: {
      vmSize: vmSize
    }
    networkProfile: {
      networkInterfaces: [
        {
          id: networkInterface.id
          properties: {
            deleteOption: 'Delete'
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
              path: '/home/${adminUsername}/.ssh/authorized_keys'
              keyData: adminSshPublicKey
            }
          ]
        }
      }
    }
    securityProfile: {
      securityType: 'TrustedLaunch'
      uefiSettings: {
        secureBootEnabled: true
        vTpmEnabled: true
      }
    }
    storageProfile: {
      imageReference: {
        publisher: 'Canonical'
        offer: 'ubuntu-24_04-lts'
        sku: 'server'
        version: 'latest'
      }
      osDisk: {
        caching: 'ReadWrite'
        createOption: 'FromImage'
        deleteOption: 'Delete'
        diskSizeGB: osDiskSizeGB
        managedDisk: {
          storageAccountType: 'StandardSSD_LRS'
        }
      }
    }
  }
}

resource bootstrapExtension 'Microsoft.Compute/virtualMachines/extensions@2024-07-01' = {
  parent: vm
  name: 'heym-bootstrap'
  location: location
  properties: {
    publisher: 'Microsoft.Azure.Extensions'
    type: 'CustomScript'
    typeHandlerVersion: '2.1'
    autoUpgradeMinorVersion: true
    protectedSettings: {
      script: base64(bootstrapScript)
    }
  }
}

output publicIPAddress string = publicIPAddress.properties.ipAddress
output sshTunnelCommand string = 'ssh -L 4017:127.0.0.1:4017 ${adminUsername}@${publicIPAddress.properties.ipAddress}'
output createAdministratorCommand string = 'sudo docker compose --project-directory /opt/heym exec -w /app/backend heym .venv/bin/python -m app.bootstrap_admin ${heymAdminEmail}'
output heymUrl string = 'http://localhost:4017'
