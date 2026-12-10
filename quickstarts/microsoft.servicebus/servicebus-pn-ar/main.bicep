@description('Name of the Event Hub namespace')
param premiumNamespaceName string

@description('MessagingUnits for premium namespace')
@allowed([
  1
  2
  4
])
param skuCapacity int = 1

@description('Name of the Namespace AuthorizationRule')
param namespaceSASKeyName string

@description('Location for all resources.')
param location string = resourceGroup().location

var customSASKeyName = '${premiumNamespaceName}/${namespaceSASKeyName}'

resource premiumNamespace 'Microsoft.ServiceBus/namespaces@2018-01-01-preview' = {
  name: premiumNamespaceName
  location: location
  kind: 'Messaging'
  sku: {
    name: 'Premium'
    tier: 'Premium'
    capacity: skuCapacity
  }
  properties: {
    createACSNamespace: true
  }
}

resource customSASKey 'Microsoft.ServiceBus/namespaces/authorizationRules@2017-04-01' = {
  name: customSASKeyName
  location: location
  properties: {
    Rights: [
      'Send'
      'Listen'
      'Manage'
    ]
  }
  dependsOn: [
    premiumNamespace
  ]
}
