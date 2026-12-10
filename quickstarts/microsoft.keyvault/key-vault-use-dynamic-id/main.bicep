@description('The location where the resources will be deployed.')
param location string = resourceGroup().location

@description('The name of the keyvault that contains the secret.')
param vaultName string

@description('The name of the secret.')
param secretName string

@description('The name of the resource group that contains the keyvault.')
param vaultResourceGroupName string

@description('The name of the subscription that contains the keyvault.')
param vaultSubscription string = subscription().subscriptionId

@description('The base URI where artifacts required by this template are located. When the template is deployed using the accompanying scripts, a private location in the subscription will be used and this value will be automatically generated.')
param _artifactsLocation string = deployment().properties.templateLink.uri

@secure()
@description('The sasToken required to access _artifactsLocation.  When the template is deployed using the accompanying scripts, a sasToken will be automatically generated.')
param _artifactsLocationSasToken string = ''

resource linkedDeployment 'Microsoft.Resources/deployments@2020-06-01' = {
  name: 'dynamicSecret'
  properties: {
    mode: 'Incremental'
    templateLink: {
      contentVersion: '1.0.0.0'
      uri: uri(_artifactsLocation, concat('./nested/sqlserver.json', _artifactsLocationSasToken))
    }
    parameters: {
      location: {
        value: location
      }
      adminLogin: {
        value: 'ghuser'
      }
      adminPassword: {
        reference: {
          keyVault: {
            id: resourceId(vaultSubscription, vaultResourceGroupName, 'Microsoft.KeyVault/vaults', vaultName)
          }
          secretName: secretName
        }
      }
    }
  }
}

output sqlFQDN string = reference('dynamicSecret').outputs.sqlFQDN.value
