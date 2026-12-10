@description('Name of the Service Bus Namespace')
param serviceBusNamespaceName string

@description('Name of the Service Bus Topic')
param serviceBusTopicName string

@description('Name of the Service Bus Topic Subscription')
param serviceBusTopicSubscriptionName string

@description('The SQL Filter of the Service Bus Topic Subscription')
param serviceBusTopicSubscriptionSqlFilter string

@description('Location for all resources.')
param location string = resourceGroup().location

resource serviceBusNamespace 'Microsoft.ServiceBus/namespaces@2018-01-01-preview' = {
  name: serviceBusNamespaceName
  location: location
}

resource topic 'Microsoft.ServiceBus/namespaces/topics@2017-04-01' = {
  parent: serviceBusNamespace
  name: serviceBusTopicName
  properties: {
    path: serviceBusTopicName
  }
}

resource subscriptions 'Microsoft.ServiceBus/namespaces/topics/subscriptions@2017-04-01' = {
  parent: topic
  name: serviceBusTopicSubscriptionName
}

resource rules 'Microsoft.ServiceBus/namespaces/topics/subscriptions/Rules@2017-04-01' = {
  parent: subscriptions
  name: '${serviceBusTopicSubscriptionName}-filter'
  properties: {
    filter: {
      sqlExpression: serviceBusTopicSubscriptionSqlFilter
    }
  }
}
