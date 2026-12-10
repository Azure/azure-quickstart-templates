param location string = resourceGroup().location

@description('Managed application name')
param applicationName string = 'applicationWithMetricsAndAlerts'

@description('Storage account name')
param storageAccountName string
param storageAccountType string = 'Standard_LRS'

@description('The base URI where artifacts required by this template are located. When the template is deployed using the accompanying scripts, a private location in the subscription will be used and this value will be automatically generated.')
param _artifactsLocation string = deployment().properties.templateLink.uri

@description('The sasToken required to access _artifactsLocation.  When the template is deployed using the accompanying scripts, a sasToken will be automatically generated.')
@secure()
param _artifactsLocationSasToken string = ''

var applicationDefinitionName = '${applicationName}_definition'
var lockLevel = 'None'
var definitionDescription = 'Sample managed application definition with metrics and alerts'
var displayName = 'Sample managed application definition with metrics and alerts'
var packageFileUri = uri(_artifactsLocation, 'artifacts/ManagedAppZip/pkg.zip${_artifactsLocationSasToken}')
var managedResourceGroupId = '${subscription().id}/resourceGroups/${applicationName}_managed'
var applicationDefinitionResourceId = applicationDefinition.id

resource applicationDefinition 'Microsoft.Solutions/applicationDefinitions@2019-07-01' = {
  name: applicationDefinitionName
  location: location
  properties: {
    lockLevel: lockLevel
    description: definitionDescription
    displayName: displayName
    packageFileUri: packageFileUri
  }
}

resource application 'Microsoft.Solutions/applications@2019-07-01' = {
  name: applicationName
  location: location
  kind: 'ServiceCatalog'
  properties: {
    managedResourceGroupId: managedResourceGroupId
    applicationDefinitionId: applicationDefinitionResourceId
    parameters: {
      location: {
        value: location
      }
      storageAccountName: {
        value: storageAccountName
      }
      storageAccountType: {
        value: storageAccountType
      }
    }
  }
}
