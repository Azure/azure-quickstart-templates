@description('SubscriptionId of the subscription that contains the templateSpec to deploy')
param templateSpecSubscriptionId string = subscription().subscriptionId

@description('Name of the resourceGroup that contains the templateSpec')
param templateSpecResourceGroupName string

@description('Name of the templateSpec')
param templateSpecName string

@description('Version for this instance of the templateSpec')
param templateSpecVersion string

@description('Location for all resources created by the templateSpec.')
param location string = resourceGroup().location

resource linkedDeployment 'Microsoft.Resources/deployments@2020-10-01' = {
  name: format('{0}-{1}-deployment', templateSpecName, templateSpecVersion)
  properties: {
    mode: 'Incremental'
    parameters: {
      location: {
        value: location
      }
      diskName: {
        value: 'disk-from-templateSpec'
      }
    }
    templateLink: {
      id: resourceId(templateSpecSubscriptionId, templateSpecResourceGroupName, 'Microsoft.Resources/templateSpecs/versions', templateSpecName, templateSpecVersion)
    }
  }
}
