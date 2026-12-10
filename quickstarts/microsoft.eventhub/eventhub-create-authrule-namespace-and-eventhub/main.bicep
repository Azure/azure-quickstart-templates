@description('Name of EventHub namespace')
param namespaceName string

@description('Name of Namespace Authorization Rule')
param namespaceAuthorizationRuleName string

@description('Name of Event Hub')
param eventHubName string

@description('Name of Eventhub Authorization Rule')
param eventhubAuthorizationRuleName string

@description('Name of Eventhub Authorization Rule')
param eventhubAuthorizationRuleName1 string

@description('Name of Consumer Group')
param consumerGroupName string

@description('Location for all resources.')
param location string = resourceGroup().location

resource namespace 'Microsoft.EventHub/namespaces@2018-01-01-preview' = {
  name: namespaceName
  location: location
  sku: {
    name: 'Standard'
  }
  properties: {
    isAutoInflateEnabled: true
    maximumThroughputUnits: 7
  }
}

resource eventhubs 'Microsoft.EventHub/namespaces/eventhubs@2017-04-01' = {
  parent: namespace
  name: eventHubName
  properties: {
    messageRetentionInDays: 4
    partitionCount: 4
  }
}

resource consumergroups 'Microsoft.EventHub/namespaces/eventhubs/consumergroups@2017-04-01' = {
  parent: eventhubs
  name: consumerGroupName
  properties: {
    userMetadata: 'User Metadata'
  }
}

resource authorizationRules 'Microsoft.EventHub/namespaces/eventhubs/authorizationRules@2017-04-01' = {
  parent: eventhubs
  name: eventhubAuthorizationRuleName
  properties: {
    rights: [
      'Send'
      'Listen'
      'Manage'
    ]
  }
}

resource authorizationRules2 'Microsoft.EventHub/namespaces/eventhubs/authorizationRules@2017-04-01' = {
  parent: eventhubs
  name: eventhubAuthorizationRuleName1
  properties: {
    rights: [
      'Send'
    ]
  }
}

resource authorizationRules3 'Microsoft.EventHub/namespaces/AuthorizationRules@2017-04-01' = {
  parent: namespace
  name: namespaceAuthorizationRuleName
  properties: {
    rights: [
      'Send'
      'Listen'
      'Manage'
    ]
  }
}
