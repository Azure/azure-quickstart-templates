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
@maxLength(24)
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
param AzureStackLCMAdminPasssword string

@description('ARB SPN\'s AppID')
@minLength(1)
param arbDeploymentAppID string

@description('ARB SPN\'s Password')
@minLength(1)
@secure()
param arbDeploymentAppSecret string

@description('ARB SPN\'s ObjectID')
@minLength(1)
param arbDeploymentSPNObjectID string

@description('Object ID of HCI Resource Provider')
@minLength(1)
param hciResourceProviderObjectID string

@description('The arc for server node Ids of the hci cluster')
param arcNodeResourceIds array = []

@description('The domain name of the Active Directory Domain Services')
param domainFqdn string = ''

@description('The object name prefix (for future use, post 2402)')
param namingPrefix string = 'hci'

@description('The ADDS OU path')
param adouPath string = ''

@description('The security level data for deploying a hci cluster')
@allowed([
  'Recommended'
  'Customized'
])
param securityLevel string = 'Recommended'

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

@description('The storage volume configuration mode')
@allowed([
  'Express'
  'InfraOnly'
  'KeepStorage'
])
param configurationMode string = 'Express'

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

@description('The physical nodes settings for deploying a hci cluster')
param physicalNodesSettings array = [
  {
    name: 'node1'
    ipv4Address: '100.69.32.64'
  }
  {
    name: 'node2'
    ipv4Address: '100.69.32.65'
  }
]

@description('The networking type for deploying a hci cluster')
@allowed([
  'switchedMultiServerDeployment'
  'switchlessMultiServerDeployment'
  'singleServerDeployment'
])
param networkingType string = 'switchedMultiServerDeployment'

@description('The networking pattern for deploying a hci cluster')
@allowed([
  'hyperConverged'
  'convergedManagementCompute'
  'convergedComputeStorage'
  'custom'
])
param networkingPattern string = 'hyperConverged'

@description('The intent list for deploying a hci cluster')
param intentList array = []

@description('The storage network list for deploying a hci cluster')
param storageNetworkList array = []

@description('The storage connectivity switchless value for deploying a hci cluster')
param storageConnectivitySwitchless bool = false

@description('The enable storage auto ip value for deploying a hci cluster')
param enableStorageAutoIp bool = true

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
var arbDeploymentSpnCredentialECEName = 'DefaultARBApplication'
var storageWitnessSecretName = '${clusterName}-WitnessStorageKey'
var LocalAdminCredentialSecretName = '${clusterName}-LocalAdminCredential'
var domainAdminSecretName = '${clusterName}-AzureStackLCMUserCredential'
var arbDeploymentSpnSecretName = '${clusterName}-DefaultARBApplication'
var storageWitnessNameVar = 'WitnessStorageKey'
var secretsLocationVar = 'https://${keyVaultName}.vault.azure.net'
var witnessTypeVar = ((witnessType == 'No Witness') ? '' : 'Cloud')
var clusterWitnessStorageAccountNameVar = ((witnessType == 'No Witness') ? '' : clusterWitnessStorageAccountName)
var AzureServiceEndpointVar = ((witnessType == 'No Witness') ? '' : 'core.windows.net')
var localAdminSecretValue = base64('${localAdminUserName}:${localAdminPassword}')
var domainAdminSecretValueVar = base64('${AzureStackLCMAdminUsername}:${AzureStackLCMAdminPasssword}')
var arbDeploymentSpnValueVar = base64('${arbDeploymentAppID}:${arbDeploymentAppSecret}')
var CloudWithnessStorageAccountIdVar = resourceId('Microsoft.Storage/storageAccounts', clusterWitnessStorageAccountName)
var deploymentSecretsList = [
  {
    secretName: storageWitnessSecretName
    eceSecretName: storageWitnessECEName
    secretLocation: 'https://${keyVaultName}.vault.azure.net/secrets/${storageWitnessSecretName}'
  }
  {
    secretName: LocalAdminCredentialSecretName
    eceSecretName: LocalAdminCredentialECEName
    secretLocation: 'https://${keyVaultName}.vault.azure.net/secrets/${LocalAdminCredentialSecretName}'
  }
  {
    secretName: domainAdminSecretName
    eceSecretName: domainAdminCredentialECEName
    secretLocation: 'https://${keyVaultName}.vault.azure.net/secrets/${domainAdminSecretName}'
  }
  {
    secretName: arbDeploymentSpnSecretName
    eceSecretName: arbDeploymentSpnCredentialECEName
    secretLocation: 'https://${keyVaultName}.vault.azure.net/secrets/${arbDeploymentSpnSecretName}'
  }
]
var answerfileSBESecrets = [
  for item in partnerCredentiallist: {
    secretName: item.secretName
    eceSecretName: item.secretName
    secretLocation: 'https://${keyVaultName}.vault.azure.net/secrets/${item.secretName}'
  }
]
var isNodeNameValid = [for item in physicalNodesSettings: ((clusterName == item.name) ? 'false' : 'true')]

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

module MOC_ARB_Role_Assignment_MOCARB_SPN_Subscription_Scope_Role_Assignment_id_location_arbDeploymentSPNObjectID './nested_MOC_ARB_Role_Assignment_MOCARB_SPN_Subscription_Scope_Role_Assignment_id_location_arbDeploymentSPNObjectID.bicep' = {
  name: 'MOC-ARB-Role-Assignment${guid('MOCARB-SPN-Subscription-Scope-Role-Assignment${resourceGroup().id}${location}${arbDeploymentSPNObjectID}')}'
  scope: subscription(subscription().subscriptionId)
  params: {
    arbDeploymentSPNObjectID1: arbDeploymentSPNObjectID
  }
}

module AzureConnectedMachineResourceManager_RoleAssignment './nested_AzureConnectedMachineResourceManager_RoleAssignment.bicep' = {
  name: 'AzureConnectedMachineResourceManager-RoleAssignment'
  scope: resourceGroup(subscription().subscriptionId, resourceGroup().name)
  params: {
    hciResourceProviderObjectID1: hciResourceProviderObjectID
  }
}

resource arcMachines 'Microsoft.HybridCompute/machines@2022-12-27' existing = [
  for item in arcNodeResourceIds: {
    name: last(split(item, '/'))
  }
]

resource default 'Microsoft.AzureStackHCI/edgeDevices@2024-09-01-preview' = [
  for (item, i) in arcNodeResourceIds: if (deploymentMode == 'Validate') {
    scope: arcMachines[i]
    name: 'default'
    kind: 'HCI'
    properties: {}
    dependsOn: [
      AzureConnectedMachineResourceManager_RoleAssignment
    ]
  }
]

module AzureStackHCIDeviceManagementRole_RoleAssignment './nested_AzureStackHCIDeviceManagementRole_RoleAssignment.bicep' = {
  name: 'AzureStackHCIDeviceManagementRole-RoleAssignment'
  scope: resourceGroup(subscription().subscriptionId, resourceGroup().name)
  params: {
    arcNodeResourceIds1: arcNodeResourceIds
  }
}

module KeyVaultSecretsUser_RoleAssignment './nested_KeyVaultSecretsUser_RoleAssignment.bicep' = {
  name: 'KeyVaultSecretsUser-RoleAssignment'
  scope: resourceGroup(subscription().subscriptionId, resourceGroup().name)
  params: {
    arcNodeResourceIds1: arcNodeResourceIds
  }
}

module AzureStackHCIConnectedInfraVMs_RoleAssignment './nested_AzureStackHCIConnectedInfraVMs_RoleAssignment.bicep' = {
  name: 'AzureStackHCIConnectedInfraVMs-RoleAssignment'
  scope: resourceGroup(subscription().subscriptionId, resourceGroup().name)
  params: {
    arcNodeResourceIds1: arcNodeResourceIds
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
    supportsHttpsTrafficOnly: true
    minimumTlsVersion: 'TLS1_2'
    networkAcls: {
      defaultAction: 'Deny'
    }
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

module isNodeNameValid_false_ClusterNameIsSameAsNodeName_NodeNameIsValid './nested_isNodeNameValid_false_ClusterNameIsSameAsNodeName_NodeNameIsValid.bicep' = {
  name: (contains(isNodeNameValid, 'false') ? '##ClusterNameIsSameAsNodeName##' : 'NodeNameIsValid')
  params: {}
}

resource cluster 'Microsoft.AzureStackHCI/clusters@2024-09-01-preview' = if (deploymentMode == 'Validate') {
  name: clusterName
  identity: {
    type: 'SystemAssigned'
  }
  location: location
  properties: {}
  dependsOn: [
    keyVault
    default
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

resource keyVaultName_arbDeploymentSpnSecret 'Microsoft.KeyVault/vaults/secrets@2021-06-01-preview' = {
  parent: keyVault
  name: '${arbDeploymentSpnSecretName}'
  location: location
  scale: null
  properties: {
    contentType: 'Secret'
    value: arbDeploymentSpnValueVar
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

resource clusterName_default 'microsoft.azurestackhci/clusters/deploymentSettings@2024-09-01-preview' = {
  parent: cluster
  name: 'default'
  properties: {
    arcNodeResourceIds: arcNodeResourceIds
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
            physicalNodes: physicalNodesSettings
            hostNetwork: {
              intents: intentList
              storageNetworks: storageNetworkList
              storageConnectivitySwitchless: storageConnectivitySwitchless
              enableStorageAutoIp: enableStorageAutoIp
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
}
