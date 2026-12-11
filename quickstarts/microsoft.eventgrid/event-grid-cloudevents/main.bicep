@description('The region where resources are deployed')
param location string = resourceGroup().location

@description('Name of Logic App')
param logicAppName string = concat('logicapp-', uniqueString(resourceGroup().id))

@description('Name of Event Grid Topic')
param eventGridTopicName string = concat('eventgridtopic-', uniqueString(resourceGroup().id))

@description('Name of Event Grid Subscription')
param eventGridSubscriptionName string = concat('eventgridsubscription-', uniqueString(resourceGroup().id))

var logicApp = {
  name: logicAppName
  resourceId: resourceId('Microsoft.Logic/workflows', logicAppName)
  location: location
  triggerId: resourceId('Microsoft.Logic/workflows/triggers', logicAppName, 'manual')
}
var eventGridTopic = {
  name: eventGridTopicName
  resourceId: resourceId('Microsoft.EventGrid/topics', eventGridTopicName)
  location: location
}
var eventGridSubscription = {
  name: eventGridSubscriptionName
  location: location
}
var tags = {
  projectUrl: 'https://github.com/Azure/azure-quickstart-templates'
  repositoryUrl: 'https://github.com/Azure/azure-quickstart-templates'
  license: 'https://raw.githubusercontent.com/Azure/azure-quickstart-templates/master/LICENSE'
}

resource workflow 'Microsoft.Logic/workflows@2019-05-01' = {
  name: logicApp.name
  location: logicApp.location
  tags: tags
  properties: {
    state: 'Enabled'
    definition: {
      '$schema': 'https://schema.management.azure.com/providers/Microsoft.Logic/schemas/2016-06-01/workflowdefinition.json#'
      contentVersion: '1.0.0.0'
      parameters: {}
      actions: {}
      triggers: {
        manual: {
          type: 'Request'
          kind: 'Http'
          inputs: {
            method: 'POST'
          }
        }
      }
    }
  }
}

resource topic 'Microsoft.EventGrid/topics@2020-06-01' = {
  name: eventGridTopic.name
  location: eventGridTopic.location
  tags: tags
  properties: {
    inputSchema: 'CloudEventV01Schema'
  }
}

resource subscription 'Microsoft.EventGrid/eventSubscriptions@2019-06-01' = {
  scope: topic
  name: eventGridSubscription.name
  location: eventGridSubscription.location
  tags: tags
  properties: {
    eventDeliverySchema: 'CloudEventV01Schema'
    destination: {
      endpointType: 'Webhook'
      properties: {
        endpointUrl: listCallbackUrl(logicApp.triggerId, '2019-05-01').value
      }
    }
    filter: {
      isSubjectCaseSensitive: false
    }
  }
  dependsOn: [
    workflow
  ]
}

output eventGridTopicEndpointUrl string = reference(eventGridTopic.name).endpoint
