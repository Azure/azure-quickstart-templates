@description('First must pass Validate prior running Deploy')
@allowed([
  'Validate'
  'Deploy'
])
param deploymentMode string = 'Validate'

@description('The KeyVault name used to store the secrets.')
param keyVaultName string

@description('Set this value as false, if you are re-using a Keyvault')
param createNewKeyVault bool = true
param softDeleteRetentionDays int = 30

@description('The name of the storage account used for KV audit logs')
param diagnosticStorageAccountName string

@description('Specifies the number of days that logs are gonna be kept. If you do not want to apply any retention policy and retain data forever, set value to 0.')
@minValue(0)
@maxValue(365)
param logsRetentionInDays int = 30

@description('Storage Account type')
@allowed([
  'Premium_LRS'
  'Premium_ZRS'
  'Standard_GRS'
  'Standard_GZRS'
  'Standard_LRS'
  'Standard_RAGRS'
  'Standard_RAGZRS'
  'Standard_ZRS'
])
param storageAccountType string = 'Standard_LRS'

@description('This name must be unique from physical node names')
@minLength(3)
@maxLength(15)
param clusterName string
param location string = resourceGroup().location
param tenantId string = subscription().tenantId

@description('Witness Type must be \'cloud\' for a 2 node cluster. It can  be empty of other cluster sizes')
@allowed([
  'Cloud'
  'No Witness'
])
param witnessType string = 'No Witness'

@description('Storage account name to be created for the cluster witness, required when Witness Type is cloud')
param clusterWitnessStorageAccountName string = ''

@description('local administrator username')
@minLength(1)
param localAdminUserName string

@description('local administrator password')
@minLength(1)
@secure()
param localAdminPassword string

@description('Deployment user username')
@minLength(1)
param AzureStackLCMAdminUsername string

@description('Deployment user password')
@minLength(1)
@secure()
param AzureStackLCMAdminPassword string

@description('Object ID of HCI Resource Provider')
@minLength(1)
param hciResourceProviderObjectID string

@description('Per-node configuration for the cluster. One object per node, self-contained so ordering does not matter and Arc id, node name, IP and iSCSI config never drift apart. Each element: { arcNodeResourceId (the Microsoft.HybridCompute/machines resource id), name (physical node name), ipv4Address (management IP), initiatorIqn (node iSCSI Qualified Name), iScsiNetworkConfig ({ adapterProperties: { jumboPacket }, adapterIPConfig: [ { networkAdapterName, vlanId, addressPrefix, optional targetPortalAddresses: [ { ipAddress, nextHop } ] } ] }) }.')
param nodes array = []

@description('The domain name of the Active Directory Domain Services')
param domainFqdn string = ''

@description('The object name prefix (for future use, post 2402)')
param namingPrefix string = 'hci'

@description('The ADDS OU path')
param adouPath string = ''

@description('The security setting driftControlEnforced data for deploying a hci cluster')
@allowed([
  true
  false
])
param driftControlEnforced bool = true

@description('The security setting credentialGuardEnforced data for deploying a hci cluster')
@allowed([
  true
  false
])
param credentialGuardEnforced bool = true

@description('The security setting smbSigningEnforced data for deploying a hci cluster')
@allowed([
  true
  false
])
param smbSigningEnforced bool = true

@description('The security setting smbClusterEncryption data for deploying a hci cluster')
@allowed([
  true
  false
])
param smbClusterEncryption bool = false

@description('The security setting bitlockerBootVolume data for deploying a hci cluster')
@allowed([
  true
  false
])
param bitlockerBootVolume bool = true

@description('The security setting bitlockerDataVolumes data for deploying a hci cluster')
@allowed([
  true
  false
])
param bitlockerDataVolumes bool = true

@description('The security setting wdacEnforced data for deploying a hci cluster')
@allowed([
  true
  false
])
param wdacEnforced bool = true

@description('The metrics data for deploying a hci cluster')
@allowed([
  true
  false
])
param streamingDataClient bool = true

@description('The location data for deploying a hci cluster')
@allowed([
  true
  false
])
param euLocation bool = false

@description('The diagnostic data for deploying a hci cluster')
@allowed([
  true
  false
])
param episodicDataUpload bool = true

@description('The storage volume configuration mode. InfraOnly is the only supported value for SAN')
@allowed([
  'InfraOnly'
])
param configurationMode string = 'InfraOnly'

@description('Infrastructure volume LUN ID (e.g. PURE1234567890ABCDEF).')
param infraVolLunId string = ''

@description('Infrastructure performance LUN ID. (e.g. PURE0987654321MNOPQR).')
param infraPerfLunId string = ''

@description('iSCSI CHAP authentication mode used by every node initiator. None: no CHAP credential is required or created. OneWay: a single CHAP credential is used (target authenticates the initiator). Mutual: the same single CHAP credential is used for both directions (initiator also authenticates the target).')
@allowed([
  'None'
  'OneWay'
  'Mutual'
])
param chapType string = 'OneWay'

@description('CHAP username (initiator name) stored alongside the CHAP secret in Key Vault. Required when chapType is OneWay or Mutual.')
param chapUsername string = ''

@description('CHAP secret shared by all nodes. Written to Key Vault as a single chapCredential secret and read on-node by the Arc machine managed identity during deployment. Required when chapType is OneWay or Mutual; ignored when chapType is None.')
@secure()
param chapCredential string = ''

@description('The subnet mask for deploying a hci cluster')
param subnetMask string = ''

@description('The default gateway for deploying a hci cluster')
param defaultGateway string = ''

@description('The starting ip address for deploying a hci cluster')
param startingIPAddress string = ''

@description('The ending ip address for deploying a hci cluster')
param endingIPAddress string = ''

@description('The dns servers for deploying a hci cluster')
param dnsServers array = [
  ''
]

@description('Allows customers to use DHCP for Hosts and Cluster IPs. If not declared, the deployment will default to static IPs. When true, GW and DNS servers are not required')
@allowed([
  true
  false
])
param useDhcp bool = false

@description('The intent list for deploying a hci cluster')
param intentList array = []

@description('SAN network configuration for the host network. Contains a clusterNetworkConfig object with: adapterProperties (bandwidthPercentageSmb [1-97], jumboPacket size in bytes, priorityValue8021ActionCluster [802.1p priority for cluster traffic], priorityValue8021ActionSmb [802.1p priority for SMB traffic]) and adapterIPConfig array (each with name [logical adapter name, e.g. clusterNetwork-A], networkAdapterName [physical NIC name, e.g. ethernet 3], vlanId [0-4095, 0 or omitted means untagged], addressPrefix [subnet in CIDR notation, e.g. 10.10.30.0/24]).')
param sanNetworkList object = {}

@description('The storage connectivity switchless value for deploying a hci cluster')
param storageConnectivitySwitchless bool = false

@description('The custom location for deploying a hci cluster')
param customLocation string = ''

@description('Solution builder extension (SBE) version')
param sbeVersion string = ''

@description('Solution builder extension (SBE) family value')
param sbeFamily string = ''

@description('Solution builder extension (SBE) publisher name')
param sbePublisher string = ''

@description('Solution builder extension (SBE) manifest source')
param sbeManifestSource string = ''

@description('Solution builder extension (SBE) creation date')
param sbeManifestCreationDate string = ''

@description('Solution builder extension (SBE) partner properties')
param partnerProperties array = []

@description('Solution builder extension (SBE) partner credential properties')
param partnerCredentiallist array = []

var storageWitnessECEName = 'WitnessStorageKey'
var LocalAdminCredentialECEName = 'LocalAdminCredential'
var domainAdminCredentialECEName = 'AzureStackLCMUserCredential'
var storageWitnessSecretName = '${clusterName}-WitnessStorageKey'
var LocalAdminCredentialSecretName = '${clusterName}-LocalAdminCredential'
var domainAdminSecretName = '${clusterName}-AzureStackLCMUserCredential'
var chapCredentialECEName = 'chapCredential'
var mutualChapCredentialECEName = 'mutualChapCredential'
var chapCredentialSecretName = '${clusterName}-chapCredential'
var chapCredentialSecretValue = base64('${chapUsername}:${chapCredential}')
var chapCredentialSecretLocation = 'https://${keyVaultName}.${KeyVaultDNS}/secrets/${chapCredentialSecretName}'
var chapOneWaySecretObject = {
  secretName: chapCredentialSecretName
  eceSecretName: chapCredentialECEName
  secretLocation: chapCredentialSecretLocation
}
var chapMutualSecretObject = {
  secretName: chapCredentialSecretName
  eceSecretName: mutualChapCredentialECEName
  secretLocation: chapCredentialSecretLocation
}
var chapSecretsList = ((chapType == 'None')
  ? json('[]')
  : ((chapType == 'Mutual')
      ? [
          chapOneWaySecretObject
          chapMutualSecretObject
        ]
      : [
          chapOneWaySecretObject
        ]))
var witnessTypeVar = ((witnessType == 'No Witness') ? '' : 'Cloud')
var clusterWitnessStorageAccountNameVar = ((witnessType == 'No Witness') ? '' : clusterWitnessStorageAccountName)
var AzureServiceEndpointVar = ((witnessType == 'No Witness')
  ? ''
  : ((environment().name == 'AzureCloud') ? 'core.windows.net' : 'core.usgovcloudapi.net'))
var localAdminSecretValue = base64('${localAdminUserName}:${localAdminPassword}')
var domainAdminSecretValueVar = base64('${AzureStackLCMAdminUsername}:${AzureStackLCMAdminPassword}')
var CloudWithnessStorageAccountIdVar = resourceId('Microsoft.Storage/storageAccounts', clusterWitnessStorageAccountName)
var KeyVaultDNS = ((environment().name == 'AzureCloud') ? 'vault.azure.net' : 'vault.usgovcloudapi.net')
var deploymentSecretsList = [
  {
    secretName: storageWitnessSecretName
    eceSecretName: storageWitnessECEName
    secretLocation: 'https://${keyVaultName}.${KeyVaultDNS}/secrets/${storageWitnessSecretName}'
  }
  {
    secretName: LocalAdminCredentialSecretName
    eceSecretName: LocalAdminCredentialECEName
    secretLocation: 'https://${keyVaultName}.${KeyVaultDNS}/secrets/${LocalAdminCredentialSecretName}'
  }
  {
    secretName: domainAdminSecretName
    eceSecretName: domainAdminCredentialECEName
    secretLocation: 'https://${keyVaultName}.${KeyVaultDNS}/secrets/${domainAdminSecretName}'
  }
]
var answerfileSBESecrets = [
  for item in partnerCredentiallist: {
    secretName: item.secretName
    eceSecretName: item.secretName
    secretLocation: 'https://${keyVaultName}.${KeyVaultDNS}/secrets/${item.secretName}'
  }
]
var isNodeNameValid = [for item in nodes: ((clusterName == item.name) ? 'false' : 'true')]
var arcNodeResourceIdsVar = [for item in nodes: item.arcNodeResourceId]
var physicalNodesVar = [
  for item in nodes: {
    name: item.name
    ipv4Address: item.ipv4Address
  }
]

resource clusterWitnessStorageAccount 'Microsoft.Storage/storageAccounts@2023-01-01' = {
  name: clusterWitnessStorageAccountName
  location: location
  sku: {
    name: storageAccountType
    tier: 'Standard'
  }
  kind: 'StorageV2'
  properties: {
    supportsHttpsTrafficOnly: true
    minimumTlsVersion: 'TLS1_2'
  }
}

resource diagnosticStorageAccount 'Microsoft.Storage/storageAccounts@2023-01-01' = if (createNewKeyVault) {
  name: diagnosticStorageAccountName
  location: location
  sku: {
    name: storageAccountType
    tier: 'Standard'
  }
  kind: 'StorageV2'
  properties: {
    publicNetworkAccess: 'Disabled'
    allowSharedKeyAccess: false
    supportsHttpsTrafficOnly: true
    minimumTlsVersion: 'TLS1_2'
    networkAcls: {
      defaultAction: 'Deny'
    }
  }
}

module AzureConnectedMachineResourceManager_RoleAssignment './nested_AzureConnectedMachineResourceManager_RoleAssignment.bicep' = {
  name: 'AzureConnectedMachineResourceManager-RoleAssignment'
  scope: resourceGroup(subscription().subscriptionId, resourceGroup().name)
  params: {
    hciResourceProviderObjectID1: hciResourceProviderObjectID
  }
}

resource nodes_arcNodeResourceId 'Microsoft.AzureStackHCI/edgeMachines@2026-10-01' = [
  for item in nodes: if (deploymentMode == 'Validate') {
    name: last(split(item.arcNodeResourceId, '/'))
    location: location
    identity: {
      type: 'SystemAssigned'
    }
    properties: {
      edgeMachineKind: 'Dedicated'
      arcMachineResourceId: item.arcNodeResourceId
    }
    dependsOn: [
      AzureConnectedMachineResourceManager_RoleAssignment
    ]
  }
]

module AzureStackHCIDeviceManagementRole_RoleAssignment './nested_AzureStackHCIDeviceManagementRole_RoleAssignment.bicep' = {
  name: 'AzureStackHCIDeviceManagementRole-RoleAssignment'
  scope: resourceGroup(subscription().subscriptionId, resourceGroup().name)
  params: {
    arcNodeResourceIds1: arcNodeResourceIdsVar
  }
}

module KeyVaultSecretsUser_RoleAssignment './nested_KeyVaultSecretsUser_RoleAssignment.bicep' = {
  name: 'KeyVaultSecretsUser-RoleAssignment'
  scope: resourceGroup(subscription().subscriptionId, resourceGroup().name)
  params: {
    arcNodeResourceIds1: arcNodeResourceIdsVar
  }
}

module AzureStackHCIConnectedInfraVMs_RoleAssignment './nested_AzureStackHCIConnectedInfraVMs_RoleAssignment.bicep' = {
  name: 'AzureStackHCIConnectedInfraVMs-RoleAssignment'
  scope: resourceGroup(subscription().subscriptionId, resourceGroup().name)
  params: {
    arcNodeResourceIds1: arcNodeResourceIdsVar
  }
}

resource keyVault 'Microsoft.KeyVault/vaults@2021-06-01-preview' = if (createNewKeyVault) {
  name: keyVaultName
  location: location
  properties: {
    enabledForDeployment: true
    enabledForTemplateDeployment: true
    enabledForDiskEncryption: true
    enableSoftDelete: false
    softDeleteRetentionInDays: softDeleteRetentionDays
    enableRbacAuthorization: true
    publicNetworkAccess: 'Enabled'
    accessPolicies: []
    tenantId: tenantId
    sku: {
      name: 'standard'
      family: 'A'
    }
  }
  dependsOn: [
    clusterWitnessStorageAccount
    diagnosticStorageAccount
  ]
}

resource keyVaultName_Microsoft_Insights_service 'Microsoft.KeyVault/vaults/providers/diagnosticsettings@2016-09-01' = if (createNewKeyVault) {
  name: '${keyVaultName}/Microsoft.Insights/service'
  location: resourceGroup().location
  properties: {
    storageAccountId: diagnosticStorageAccount.id
    logs: [
      {
        category: 'AuditEvent'
        enabled: true
        retentionPolicy: {
          enabled: true
          days: logsRetentionInDays
        }
      }
    ]
  }
  dependsOn: [
    keyVault
  ]
}

resource keyVaultName_chapCredentialSecret 'Microsoft.KeyVault/vaults/secrets@2021-06-01-preview' = if (chapType != 'None') {
  parent: keyVault
  name: '${chapCredentialSecretName}'
  location: location
  scale: null
  properties: {
    contentType: 'Secret'
    value: chapCredentialSecretValue
    attributes: {
      enabled: true
    }
  }
}

resource nodes_arcNodeResourceId_default 'Microsoft.AzureStackHCI/edgeMachines/deploymentSettings@2026-10-01' = [
  for (item, i) in nodes: if (deploymentMode == 'Validate') {
    name: '${last(split(item.arcNodeResourceId,'/'))}/default'
    properties: {
      deploymentConfiguration: {
        version: '1.0.0.0'
        scaleUnits: [
          {
            deploymentData: {
              storageType: 'SANISCSI'
              iScsiConfig: {
                initiatorIqn: item.initiatorIqn
                iScsiNetworkConfig: item.iScsiNetworkConfig
                chapSettings: {
                  chapType: chapType
                }
              }
              secrets: chapSecretsList
            }
          }
        ]
      }
    }
    dependsOn: [
      nodes_arcNodeResourceId[i]
      keyVault
      keyVaultName_chapCredentialSecret
      KeyVaultSecretsUser_RoleAssignment
    ]
  }
]

module isNodeNameValid_false_ClusterNameIsSameAsNodeName_NodeNameIsValid './nested_isNodeNameValid_false_ClusterNameIsSameAsNodeName_NodeNameIsValid.bicep' = {
  name: (contains(isNodeNameValid, 'false') ? '##ClusterNameIsSameAsNodeName##' : 'NodeNameIsValid')
  params: {}
}

resource cluster 'Microsoft.AzureStackHCI/clusters@2026-10-01' = if (deploymentMode == 'Validate') {
  name: clusterName
  identity: {
    type: 'SystemAssigned'
  }
  location: location
  properties: {}
  dependsOn: [
    keyVault
    nodes_arcNodeResourceId
    isNodeNameValid_false_ClusterNameIsSameAsNodeName_NodeNameIsValid
  ]
}

resource keyVaultName_domainAdminSecret 'Microsoft.KeyVault/vaults/secrets@2021-06-01-preview' = {
  parent: keyVault
  name: '${domainAdminSecretName}'
  location: location
  scale: null
  properties: {
    contentType: 'Secret'
    value: domainAdminSecretValueVar
    attributes: {
      enabled: true
    }
  }
}

resource keyVaultName_LocalAdminCredentialSecret 'Microsoft.KeyVault/vaults/secrets@2021-06-01-preview' = {
  parent: keyVault
  name: '${LocalAdminCredentialSecretName}'
  location: location
  scale: null
  properties: {
    contentType: 'Secret'
    value: localAdminSecretValue
    attributes: {
      enabled: true
    }
  }
}

resource keyVaultName_storageWitnessSecret 'Microsoft.KeyVault/vaults/secrets@2021-06-01-preview' = {
  parent: keyVault
  name: '${storageWitnessSecretName}'
  location: location
  scale: null
  properties: {
    contentType: 'Secret'
    value: base64(listKeys(CloudWithnessStorageAccountIdVar, '2019-04-01').keys[0].value)
    attributes: {
      enabled: true
    }
  }
}

resource keyVaultName_partnerCredentialList_secret 'Microsoft.KeyVault/vaults/secrets@2021-06-01-preview' = [
  for item in partnerCredentiallist: if (!empty(partnerCredentiallist)) {
    name: '${keyVaultName}/${item.secretName}'
    location: location
    properties: {
      contentType: 'Secret'
      value: base64(item.secretValue)
      attributes: {
        enabled: true
      }
    }
    dependsOn: [
      keyVault
    ]
  }
]

resource clusterName_default 'microsoft.azurestackhci/clusters/deploymentSettings@2026-10-01' = {
  parent: cluster
  name: 'default'
  properties: {
    arcNodeResourceIds: arcNodeResourceIdsVar
    deploymentMode: deploymentMode
    deploymentConfiguration: {
      version: '10.0.0.0'
      scaleUnits: [
        {
          deploymentData: {
            securitySettings: {
              hvciProtection: true
              drtmProtection: true
              driftControlEnforced: driftControlEnforced
              credentialGuardEnforced: credentialGuardEnforced
              smbSigningEnforced: smbSigningEnforced
              smbClusterEncryption: smbClusterEncryption
              sideChannelMitigationEnforced: true
              bitlockerBootVolume: bitlockerBootVolume
              bitlockerDataVolumes: bitlockerDataVolumes
              wdacEnforced: wdacEnforced
            }
            observability: {
              streamingDataClient: streamingDataClient
              euLocation: euLocation
              episodicDataUpload: episodicDataUpload
            }
            cluster: {
              name: clusterName
              witnessType: witnessTypeVar
              witnessPath: ''
              cloudAccountName: clusterWitnessStorageAccountNameVar
              azureServiceEndpoint: AzureServiceEndpointVar
            }
            storage: {
              configurationMode: configurationMode
              storageType: 'SAN'
              san: {
                infraVolLunId: infraVolLunId
                infraPerfLunId: infraPerfLunId
              }
            }
            namingPrefix: namingPrefix
            domainFqdn: domainFqdn
            infrastructureNetwork: [
              {
                subnetMask: subnetMask
                gateway: defaultGateway
                ipPools: [
                  {
                    startingAddress: startingIPAddress
                    endingAddress: endingIPAddress
                  }
                ]
                dnsServers: dnsServers
                useDhcp: useDhcp
              }
            ]
            physicalNodes: physicalNodesVar
            hostNetwork: {
              intents: intentList
              sanNetworks: sanNetworkList
              storageConnectivitySwitchless: storageConnectivitySwitchless
            }
            adouPath: adouPath
            secrets: deploymentSecretsList
            optionalServices: {
              customLocation: customLocation
            }
          }
          sbePartnerInfo: {
            sbeDeploymentInfo: {
              version: sbeVersion
              family: sbeFamily
              publisher: sbePublisher
              sbeManifestSource: sbeManifestSource
              sbeManifestCreationDate: ((!empty(sbeManifestCreationDate)) ? sbeManifestCreationDate : json('null'))
            }
            partnerProperties: partnerProperties
            credentialList: answerfileSBESecrets
          }
        }
      ]
    }
  }
  dependsOn: [
    nodes_arcNodeResourceId_default
  ]
}
