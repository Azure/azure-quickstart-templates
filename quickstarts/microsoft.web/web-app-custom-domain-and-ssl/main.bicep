@description('Location for all resources.')
param location string = resourceGroup().location

@description('The name of the web app that you wish to create.')
param webAppName string

@description('The custom hostname that you wish to add.')
param customHostname string

@description('Existing Key Vault resource Id for the SSL certificate, leave this blank if not enabling SSL')
param existingKeyVaultId string = ''

@description('Key Vault Secret that contains a PFX certificate, leave this blank if not enabling SSL')
param existingKeyVaultSecretName string = ''

var appServicePlanName = '${webAppName}-asp-${uniqueString(resourceGroup().id)}'
var certificateName = '${webAppName}-cert'
var enableSSL = (!empty(existingKeyVaultId))

resource appServicePlan 'Microsoft.Web/serverfarms@2019-08-01' = {
  name: appServicePlanName
  location: location
  properties: {
    name: appServicePlanName
  }
  sku: {
    name: 'P1'
    tier: 'Premium'
    size: '1'
    family: 'P'
    capacity: '1'
  }
}

resource webApp 'Microsoft.Web/sites@2019-08-01' = {
  name: webAppName
  location: location
  properties: {
    name: webAppName
    serverFarmId: resourceId('Microsoft.Web/serverFarms', appServicePlanName)
  }
  dependsOn: [
    appServicePlan
  ]
}

resource certificate 'Microsoft.Web/certificates@2019-08-01' = if (enableSSL) {
  name: certificateName
  location: location
  properties: {
    keyVaultId: existingKeyVaultId
    keyVaultSecretName: existingKeyVaultSecretName
    serverFarmId: resourceId('Microsoft.Web/serverFarms', appServicePlanName)
  }
  dependsOn: [
    webApp
  ]
}

resource hostnameBinding 'Microsoft.Web/sites/hostnameBindings@2019-08-01' = {
  name: '${webAppName}/${customHostname}'
  location: location
  properties: {
    sslState: (enableSSL ? 'SniEnabled' : json('null'))
    thumbprint: (enableSSL ? reference(resourceId('Microsoft.Web/certificates', certificateName)).Thumbprint : json('null'))
  }
  dependsOn: [
    certificate
  ]
}
