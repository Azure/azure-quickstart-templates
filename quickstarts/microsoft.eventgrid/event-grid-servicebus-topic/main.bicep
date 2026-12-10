@description('Unique name of the Service Bus namespace')
param serviceBusNamespaceName string = concat('sb-', uniqueString(resourceGroup().id))

@description('Name of the Topic')
param serviceBusTopicName string = 'sbt-topic'

@description('Unique name of the Event Grid custom topic.')
param eventGridTopicName string = concat('egt-', uniqueString(resourceGroup().id, serviceBusNamespaceName))

@description('The name of the Event Grid custom topic\'s subscription.')
param eventGridSubscriptionName string = 'evg-subscription'

@description('The location in which the Event Grid resources should be deployed.')
param location string = resourceGroup().location

resource serviceBusNamespace 'Microsoft.ServiceBus/namespaces@2018-01-01-preview' = {
  name: serviceBusNamespaceName
  location: location
  sku: {
    name: 'Standard'
  }
  properties: {}
}

resource serviceBusTopic 'Microsoft.ServiceBus/namespaces/topics@2017-04-01' = {
  parent: serviceBusNamespace
  name: serviceBusTopicName
  properties: {
    path: serviceBusTopicName
  }
}

resource eventGridTopic 'Microsoft.EventGrid/topics@2020-06-01' = {
  name: eventGridTopicName
  location: location
  dependsOn: [
    serviceBusNamespace
  ]
}

resource eventGridSubscription 'Microsoft.EventGrid/eventSubscriptions@2020-01-01-preview' = {
  scope: eventGridTopic
  name: eventGridSubscriptionName
  location: location
  properties: {
    destination: {
      endpointType: 'ServiceBusTopic'
      properties: {
        resourceId: resourceId('Microsoft.ServiceBus/namespaces/topics', serviceBusNamespaceName, serviceBusTopicName)
      }
    }
    eventDeliverySchema: 'EventGridSchema'
    filter: {
      isSubjectCaseSensitive: false
    }
  }
}
