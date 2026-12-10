@description('Subject name of the certificate.')
param SubjectName string

@description('App Service Plan Name where certificate will be imported to.')
param AppServicePlanName string

@description('Location of app service plan.')
param Location string = resourceGroup().location

@description('Name of the resourceGroup.')
param resourceGroupName string = resourceGroup().name

resource certificate 'Microsoft.Web/certificates@2020-12-01' = {
  location: Location
  name: '${SubjectName}-${AppServicePlanName}'
  properties: {
    serverFarmId: resourceId(resourceGroupName, 'Microsoft.Web/serverfarms/', AppServicePlanName)
    canonicalName: SubjectName
    domainValidationMethod: 'http-token'
  }
}
