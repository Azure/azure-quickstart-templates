@description('Name of the resource')
@maxLength(15)
param baseResourceName string

@description('Name of the app setting')
@maxLength(24)
param appSettingName string

@description('Array with the names for the environment slots')
@maxLength(19)
param environments array = [
  'Dev'
  'QA'
  'UAT'
  'Preview'
]

@description('Location for all resources.')
param location string = resourceGroup().location

var standardPlanMaxAdditionalSlots = 4
var webAppPortalName = '${baseResourceName}Portal'
var appServicePlanName = 'AppServicePlan-${baseResourceName}'
var stickyAppSettingName = '${appSettingName}-sticky'

resource appServicePlan 'Microsoft.Web/serverfarms@2020-06-01' = {
  kind: 'app'
  name: appServicePlanName
  location: location
  tags: {
    displayName: 'AppServicePlan'
  }
  properties: {}
  sku: {
    name: ((length(environments) <= standardPlanMaxAdditionalSlots) ? 'S1' : 'P1')
  }
}

resource webAppPortal 'Microsoft.Web/sites@2020-06-01' = {
  kind: 'app'
  name: webAppPortalName
  location: location
  tags: {
    displayName: 'WebApp'
  }
  properties: {
    serverFarmId: appServicePlan.id
    siteConfig: {
      appSettings: [
        {
          name: appSettingName
          value: 'value'
        }
        {
          name: stickyAppSettingName
          value: 'value'
        }
      ]
    }
  }
}

resource webAppPortalName_environments 'Microsoft.Web/sites/slots@2020-06-01' = [
  for item in environments: {
    name: '${webAppPortalName}/${item}'
    kind: 'app'
    location: location
    tags: {
      displayName: 'WebAppSlots'
    }
    properties: {
      serverFarmId: resourceId('Microsoft.Web/serverfarms', appServicePlanName)
    }
    dependsOn: [
      webAppPortal
    ]
  }
]

resource webAppPortalName_slotconfignames 'Microsoft.Web/sites/config@2020-06-01' = {
  parent: webAppPortal
  name: 'slotconfignames'
  properties: {
    appSettingNames: [
      stickyAppSettingName
    ]
  }
}
