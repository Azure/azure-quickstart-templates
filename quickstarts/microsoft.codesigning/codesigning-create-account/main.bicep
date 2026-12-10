@description('The name of the Trusted Signing account to be created.')
@minLength(3)
@maxLength(15)
param accountName string

@description('The location of the resources')
param location string = resourceGroup().location

@description('The SKU of the Trusted Signing account to be created.')
@allowed([
  'Basic'
  'Premium'
])
param skuName string = 'Basic'

resource account 'microsoft.codesigning/codesigningaccounts@2024-09-30-preview' = {
  name: accountName
  location: location
  properties: {
    provisioningState: 'Succeeded'
    sku: {
      name: skuName
    }
  }
}
