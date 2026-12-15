@description('Web App name.')
@minLength(2)
param appServiceWebAppName string = 'webApp-${uniqueString(resourceGroup().id)}'

@description('App Service Plan name.')
@minLength(2)
param appServicePlanName string = 'webApp-${uniqueString(resourceGroup().id)}'
param skuTier string = 'P1v3'
param location string = resourceGroup().location

resource appServiceWebApp 'Microsoft.Web/sites@2024-11-01' = {
  name: appServiceWebAppName
  location: location
  tags: {
    'hidden-related:${appServicePlan.id}': 'empty'
  }
  properties: {
    siteConfig: {
      appSettings: [
        {
          name: 'PORT'
          value: '80'
        }
      ]
      appCommandLine: ''
      windowsFxVersion: 'DOCKER|mcr.microsoft.com/dotnet/framework/samples:aspnetapp'
    }
    serverFarmId: appServicePlan.id 
  }
}

resource appServicePlan 'Microsoft.Web/serverfarms@2024-11-01' = {
  name: appServicePlanName
  location: location
  sku: {
    name: skuTier
  }
  kind: 'windows'
  properties: {
    hyperV: true
  }
}
