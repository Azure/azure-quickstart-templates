@description('Name of the Service Bus namespace')
param serviceBusNamespaceName string

@description('Name of the Namespace AuthorizationRule')
param namespaceAuthorizationRuleName string

@description('Name of the Queue')
param serviceBusQueueName string

@description('Name of the Queue AuthorizationRule')
param queueAuthorizationRuleName string

@description('Location for all resources.')
param location string = resourceGroup().location

var namespaceAuthRuleName = '${serviceBusNamespaceName}/${namespaceAuthorizationRuleName}'

resource serviceBusNamespace 'Microsoft.ServiceBus/namespaces@2018-01-01-preview' = {
  name: serviceBusNamespaceName
  location: location
  sku: {
    name: 'Standard'
    tier: 'Standard'
  }
  properties: {}
}

resource queues 'Microsoft.ServiceBus/namespaces/Queues@2017-04-01' = {
  parent: serviceBusNamespace
  name: serviceBusQueueName
  properties: {
    lockDuration: 'PT5M'
    maxSizeInMegabytes: '1024'
    requiresDuplicateDetection: 'false'
    requiresSession: 'false'
    defaultMessageTimeToLive: 'P10675199DT2H48M5.4775807S'
    deadLetteringOnMessageExpiration: 'false'
    duplicateDetectionHistoryTimeWindow: 'PT10M'
    maxDeliveryCount: '10'
    autoDeleteOnIdle: 'P10675199DT2H48M5.4775807S'
    enablePartitioning: 'false'
    enableExpress: 'false'
  }
}

resource authorizationRules 'Microsoft.ServiceBus/namespaces/Queues/AuthorizationRules@2017-04-01' = {
  parent: queues
  name: queueAuthorizationRuleName
  properties: {
    rights: [
      'Listen'
    ]
  }
}

resource namespaceAuthRule 'Microsoft.ServiceBus/namespaces/authorizationRules@2017-04-01' = {
  name: namespaceAuthRuleName
  location: location
  properties: {
    rights: [
      'Send'
    ]
  }
  dependsOn: [
    serviceBusNamespace
  ]
}
