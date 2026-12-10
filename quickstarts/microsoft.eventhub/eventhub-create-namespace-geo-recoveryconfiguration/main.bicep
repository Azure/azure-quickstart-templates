@description('Name of Event Hub namespace')
param eventHubNamespaceNamePrimary string

@description('Name of Event Hub namespace')
param eventHubNamespaceNameSecondary string

@description('Name of Geo-Recovery Configuration Alias')
param aliasName string

@description('The messaging tier for Event Hub namespace')
@allowed([
  'Basic'
  'Standard'
])
param eventhubSku string = 'Standard'

@description('MessagingUnits for namespace')
@allowed([
  1
  2
  4
])
param skuCapacity int = 1

@description('Location of Primary namespace')
param locationPrimaryNamepsace string

@description('Location of Secondary namespace')
param locationSecondaryNamepsace string

resource secondaryNamespace 'Microsoft.EventHub/namespaces@2018-01-01-preview' = {
  name: eventHubNamespaceNameSecondary
  location: locationSecondaryNamepsace
  sku: {
    name: eventhubSku
    tier: eventhubSku
    capacity: skuCapacity
  }
  tags: {
    tag1: 'value1'
    tag2: 'value2'
  }
}

resource primaryNamespace 'Microsoft.EventHub/namespaces@2018-01-01-preview' = {
  name: eventHubNamespaceNamePrimary
  location: locationPrimaryNamepsace
  sku: {
    name: eventhubSku
    tier: eventhubSku
    capacity: skuCapacity
  }
  tags: {
    tag1: 'value1'
    tag2: 'value2'
  }
  dependsOn: [
    secondaryNamespace
  ]
}

resource disasterRecoveryConfig 'Microsoft.EventHub/namespaces/disasterRecoveryConfigs@2017-04-01' = {
  parent: primaryNamespace
  name: aliasName
  properties: {
    partnerNamespace: resourceId('Microsoft.EventHub/namespaces', eventHubNamespaceNameSecondary)
  }
}
