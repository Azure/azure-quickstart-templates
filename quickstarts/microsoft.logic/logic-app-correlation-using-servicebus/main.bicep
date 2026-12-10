@description('The Service Bus namespace name. This value should be globally unique!')
param serviceBusNamespace string = uniqueString(resourceGroup().id, deployment().name)

@description('Name of the client Logic App')
param clientLogicApp string = 'ClientLogicApp'

@description('Name of the backend Logic App')
param backendLogicApp string = 'BackendLogicApp'

@description('Name of the transformation Logic App')
param transformationLogicApp string = 'TransformationLogicApp'

@description('The name of the topic for routing messages.')
param messageRoutingTopic string = 'messagerouting'

@description('The name of the topic subscription towards the client Logic App.')
param clientLogicAppSubscription string = 'ToClientLogicApp'

@description('The name of the topic subscription towards the backend Logic App.')
param backendLogicAppSubscription string = 'ToBackendLogicApp'

@description('The name of the topic subscription towards the transformation Logic App.')
param transformationLogicAppSubscription string = 'ToTransformationLogicApp'

@description('The name of the connection to Service Bus created for Logic Apps.')
param serviceBusConnection string = 'servicebus'

@description('Location for all resources.')
param location string = resourceGroup().location

resource backendWorkflow 'Microsoft.Logic/workflows@2019-05-01' = {
  name: backendLogicApp
  location: location
  properties: {
    state: 'Enabled'
    definition: {
      '$schema': 'https://schema.management.azure.com/providers/Microsoft.Logic/schemas/2016-06-01/workflowdefinition.json#'
      contentVersion: '1.0.0.0'
      parameters: {
        '$connections': {
          defaultValue: {}
          type: 'Object'
        }
      }
      triggers: {
        'When_a_message_is_received_in_a_topic_subscription_(peek-lock)': {
          recurrence: {
            frequency: 'Second'
            interval: 30
          }
          type: 'ApiConnection'
          inputs: {
            host: {
              connection: {
                name: '@parameters(\'$connections\')[\'servicebus\'][\'connectionId\']'
              }
            }
            method: 'get'
            path: '/@{encodeURIComponent(encodeURIComponent(\'messagerouting\'))}/subscriptions/@{encodeURIComponent(\'To${backendLogicApp}\')}/messages/head/peek'
            queries: {
              sessionId: 'Next Available'
              subscriptionType: 'Main'
            }
          }
        }
      }
      actions: {
        Complete_the_message_in_a_topic_subscription: {
          runAfter: {
            Send_message: [
              'Succeeded'
            ]
          }
          type: 'ApiConnection'
          inputs: {
            host: {
              connection: {
                name: '@parameters(\'$connections\')[\'servicebus\'][\'connectionId\']'
              }
            }
            method: 'delete'
            path: '/@{encodeURIComponent(encodeURIComponent(\'messagerouting\'))}/subscriptions/@{encodeURIComponent(\'To${backendLogicApp}\')}/messages/complete'
            queries: {
              lockToken: '@triggerBody()?[\'LockToken\']'
              sessionId: '@triggerBody()?[\'SessionId\']'
              subscriptionType: 'Main'
            }
          }
        }
        HTTP: {
          type: 'Http'
          inputs: {
            body: '@base64ToString(triggerBody()?[\'ContentData\'])'
            headers: {
              'Content-Type': 'application/json'
            }
            method: 'POST'
            uri: 'https://demo5633756.mockable.io/order'
          }
        }
        Send_message: {
          runAfter: {
            HTTP: [
              'Succeeded'
            ]
          }
          type: 'ApiConnection'
          inputs: {
            body: {
              ContentData: '@{base64(concat(\'{\',\'\n\',\'    "Content":\',body(\'HTTP\'),\',\',\'\n\',\'    "StatusCode":\',outputs(\'HTTP\')[\'statusCode\'],\'\n\',\'}\'))}'
              ContentType: 'application/json'
              Properties: {
                Source: backendLogicApp
              }
              SessionId: '@triggerBody()?[\'SessionId\']'
            }
            host: {
              connection: {
                name: '@parameters(\'$connections\')[\'servicebus\'][\'connectionId\']'
              }
            }
            method: 'post'
            path: '/@{encodeURIComponent(encodeURIComponent(\'messagerouting\'))}/messages'
            queries: {
              systemProperties: 'None'
            }
          }
        }
      }
      outputs: {}
    }
    parameters: {
      '$connections': {
        value: {
          servicebus: {
            connectionId: connection.id
            connectionName: 'servicebus'
            id: subscriptionResourceId('Microsoft.Web/locations/managedApis', location, 'servicebus')
          }
        }
      }
    }
  }
}

resource clientWorkflow 'Microsoft.Logic/workflows@2019-05-01' = {
  name: clientLogicApp
  location: location
  properties: {
    state: 'Enabled'
    definition: {
      '$schema': 'https://schema.management.azure.com/providers/Microsoft.Logic/schemas/2016-06-01/workflowdefinition.json#'
      contentVersion: '1.0.0.0'
      parameters: {
        '$connections': {
          defaultValue: {}
          type: 'Object'
        }
      }
      triggers: {
        manual: {
          type: 'Request'
          kind: 'Http'
          inputs: {
            schema: {
              properties: {
                Amount: {
                  type: 'string'
                }
                Customer: {
                  type: 'string'
                }
                Product: {
                  type: 'string'
                }
              }
              type: 'object'
            }
          }
        }
      }
      actions: {
        For_each: {
          foreach: '@body(\'Get_messages_from_a_topic_subscription_(peek-lock)\')'
          actions: {
            Complete_the_message_in_a_topic_subscription: {
              type: 'ApiConnection'
              inputs: {
                host: {
                  connection: {
                    name: '@parameters(\'$connections\')[\'servicebus\'][\'connectionId\']'
                  }
                }
                method: 'delete'
                path: '/@{encodeURIComponent(encodeURIComponent(\'messagerouting\'))}/subscriptions/@{encodeURIComponent(\'To${clientLogicApp}\')}/messages/complete'
                queries: {
                  lockToken: '@items(\'For_each\')?[\'LockToken\']'
                  sessionId: '@items(\'For_each\')?[\'SessionId\']'
                  subscriptionType: 'Main'
                }
              }
            }
          }
          runAfter: {
            Response: [
              'Succeeded'
            ]
          }
          type: 'Foreach'
        }
        'Get_messages_from_a_topic_subscription_(peek-lock)': {
          runAfter: {
            Send_message: [
              'Succeeded'
            ]
          }
          type: 'ApiConnection'
          inputs: {
            host: {
              connection: {
                name: '@parameters(\'$connections\')[\'servicebus\'][\'connectionId\']'
              }
            }
            method: 'get'
            path: '/@{encodeURIComponent(encodeURIComponent(\'messagerouting\'))}/subscriptions/@{encodeURIComponent(\'To${clientLogicApp}\')}/messages/batch/peek'
            queries: {
              maxMessageCount: 1
              sessionId: '@variables(\'MyUniqueIdentifier\')'
              subscriptionType: 'Main'
            }
          }
        }
        Initialize_variable: {
          type: 'InitializeVariable'
          inputs: {
            variables: [
              {
                name: 'MyUniqueIdentifier'
                type: 'string'
                value: '@{guid()}'
              }
            ]
          }
        }
        Parse_JSON: {
          runAfter: {
            'Get_messages_from_a_topic_subscription_(peek-lock)': [
              'Succeeded'
            ]
          }
          type: 'ParseJson'
          inputs: {
            content: '@base64ToString(body(\'Get_messages_from_a_topic_subscription_(peek-lock)\')?[0]?[\'ContentData\'])'
            schema: {
              properties: {
                Content: {
                  properties: {
                    MyBackendResponse: {
                      type: 'string'
                    }
                  }
                  type: 'object'
                }
                StatusCode: {
                  type: 'integer'
                }
              }
              type: 'object'
            }
          }
        }
        Response: {
          runAfter: {
            Parse_JSON: [
              'Succeeded'
            ]
          }
          type: 'Response'
          kind: 'Http'
          inputs: {
            body: '@body(\'Parse_JSON\')?[\'Content\']'
            statusCode: '@body(\'Parse_JSON\')?[\'StatusCode\']'
          }
        }
        Send_message: {
          runAfter: {
            Initialize_variable: [
              'Succeeded'
            ]
          }
          type: 'ApiConnection'
          inputs: {
            body: {
              ContentData: '@{base64(triggerBody())}'
              ContentType: 'application/json'
              Properties: {
                Source: clientLogicApp
              }
              SessionId: '@variables(\'MyUniqueIdentifier\')'
            }
            host: {
              connection: {
                name: '@parameters(\'$connections\')[\'servicebus\'][\'connectionId\']'
              }
            }
            method: 'post'
            path: '/@{encodeURIComponent(encodeURIComponent(\'messagerouting\'))}/messages'
            queries: {
              systemProperties: 'None'
            }
          }
        }
      }
      outputs: {}
    }
    parameters: {
      '$connections': {
        value: {
          servicebus: {
            connectionId: connection.id
            connectionName: 'servicebus'
            id: subscriptionResourceId('Microsoft.Web/locations/managedApis', location, 'servicebus')
          }
        }
      }
    }
  }
}

resource transformationWorkflow 'Microsoft.Logic/workflows@2019-05-01' = {
  name: transformationLogicApp
  location: location
  properties: {
    state: 'Enabled'
    definition: {
      '$schema': 'https://schema.management.azure.com/providers/Microsoft.Logic/schemas/2016-06-01/workflowdefinition.json#'
      contentVersion: '1.0.0.0'
      parameters: {
        '$connections': {
          defaultValue: {}
          type: 'Object'
        }
      }
      triggers: {
        'When_a_message_is_received_in_a_topic_subscription_(peek-lock)': {
          recurrence: {
            frequency: 'Second'
            interval: 30
          }
          type: 'ApiConnection'
          inputs: {
            host: {
              connection: {
                name: '@parameters(\'$connections\')[\'servicebus\'][\'connectionId\']'
              }
            }
            method: 'get'
            path: '/@{encodeURIComponent(encodeURIComponent(\'messagerouting\'))}/subscriptions/@{encodeURIComponent(\'To${transformationLogicApp}\')}/messages/head/peek'
            queries: {
              sessionId: 'Next Available'
              subscriptionType: 'Main'
            }
          }
        }
      }
      actions: {
        Complete_the_message_in_a_topic_subscription: {
          runAfter: {
            Send_message: [
              'Succeeded'
            ]
          }
          type: 'ApiConnection'
          inputs: {
            host: {
              connection: {
                name: '@parameters(\'$connections\')[\'servicebus\'][\'connectionId\']'
              }
            }
            method: 'delete'
            path: '/@{encodeURIComponent(encodeURIComponent(\'messagerouting\'))}/subscriptions/@{encodeURIComponent(\'To${transformationLogicApp}\')}/messages/complete'
            queries: {
              lockToken: '@triggerBody()?[\'LockToken\']'
              sessionId: '@triggerBody()?[\'SessionId\']'
              subscriptionType: 'Main'
            }
          }
        }
        Compose: {
          runAfter: {
            Parse_JSON: [
              'Succeeded'
            ]
          }
          type: 'Compose'
          inputs: {
            AmountOrdered: '@{body(\'Parse_JSON\')?[\'Amount\']}'
            CustomerName: '@{body(\'Parse_JSON\')?[\'Customer\']}'
            OrderedProduct: '@{body(\'Parse_JSON\')?[\'Product\']}'
          }
        }
        Parse_JSON: {
          type: 'ParseJson'
          inputs: {
            content: '@base64ToString(triggerBody()?[\'ContentData\'])'
            schema: {
              properties: {
                Amount: {
                  type: 'string'
                }
                Customer: {
                  type: 'string'
                }
                Product: {
                  type: 'string'
                }
              }
              type: 'object'
            }
          }
        }
        Send_message: {
          runAfter: {
            Compose: [
              'Succeeded'
            ]
          }
          type: 'ApiConnection'
          inputs: {
            body: {
              ContentData: '@{base64(outputs(\'Compose\'))}'
              ContentType: 'application/json'
              Properties: {
                Source: transformationLogicApp
              }
              SessionId: '@triggerBody()?[\'SessionId\']'
            }
            host: {
              connection: {
                name: '@parameters(\'$connections\')[\'servicebus\'][\'connectionId\']'
              }
            }
            method: 'post'
            path: '/@{encodeURIComponent(encodeURIComponent(\'messagerouting\'))}/messages'
            queries: {
              systemProperties: 'None'
            }
          }
        }
      }
      outputs: {}
    }
    parameters: {
      '$connections': {
        value: {
          servicebus: {
            connectionId: connection.id
            connectionName: 'servicebus'
            id: subscriptionResourceId('Microsoft.Web/locations/managedApis', location, 'servicebus')
          }
        }
      }
    }
  }
}

resource namespace 'Microsoft.ServiceBus/namespaces@2017-04-01' = {
  sku: {
    name: 'Standard'
    tier: 'Standard'
  }
  name: serviceBusNamespace
  location: location
  properties: {
    metricId: '${subscription().subscriptionId}:router${serviceBusNamespace}'
    createdAt: '2018-04-07T12:06:43.41Z'
    updatedAt: '2018-04-07T12:07:09.597Z'
    serviceBusEndpoint: 'https://${serviceBusNamespace}.servicebus.windows.net:443/'
    status: 'Active'
  }
}

resource connection 'Microsoft.Web/connections@2016-06-01' = {
  name: serviceBusConnection
  location: location
  properties: {
    displayName: 'Router'
    api: {
      id: subscriptionResourceId('Microsoft.Web/locations/managedApis', location, 'servicebus')
    }
    parameterValues: {
      connectionString: listKeys(namespaceAuthorizationRule.id, '2017-04-01').primaryConnectionString
    }
  }
}

resource namespaceAuthorizationRule 'Microsoft.ServiceBus/namespaces/AuthorizationRules@2017-04-01' = {
  parent: namespace
  name: 'RootManageSharedAccessKey'
  location: location
  properties: {
    rights: [
      'Listen'
      'Manage'
      'Send'
    ]
  }
}

resource routingTopic 'Microsoft.ServiceBus/namespaces/topics@2017-04-01' = {
  parent: namespace
  name: messageRoutingTopic
  location: location
  properties: {
    defaultMessageTimeToLive: 'P14D'
    maxSizeInMegabytes: 1024
    requiresDuplicateDetection: false
    duplicateDetectionHistoryTimeWindow: 'PT10M'
    enableBatchedOperations: true
    status: 'Active'
    supportOrdering: false
    autoDeleteOnIdle: 'P10675199DT2H48M5.4775807S'
    enablePartitioning: true
    enableExpress: false
  }
}

resource backendSubscription 'Microsoft.ServiceBus/namespaces/topics/subscriptions@2017-04-01' = {
  parent: routingTopic
  name: backendLogicAppSubscription
  location: location
  properties: {
    lockDuration: 'PT30S'
    requiresSession: true
    defaultMessageTimeToLive: 'P14D'
    deadLetteringOnMessageExpiration: false
    deadLetteringOnFilterEvaluationExceptions: false
    maxDeliveryCount: 10
    status: 'Active'
    enableBatchedOperations: false
    autoDeleteOnIdle: 'P10675199DT2H48M5.4775807S'
  }
  dependsOn: [
    namespace
  ]
}

resource clientSubscription 'Microsoft.ServiceBus/namespaces/topics/subscriptions@2017-04-01' = {
  parent: routingTopic
  name: clientLogicAppSubscription
  location: location
  properties: {
    lockDuration: 'PT30S'
    requiresSession: true
    defaultMessageTimeToLive: 'P14D'
    deadLetteringOnMessageExpiration: false
    deadLetteringOnFilterEvaluationExceptions: false
    maxDeliveryCount: 10
    status: 'Active'
    enableBatchedOperations: false
    autoDeleteOnIdle: 'P10675199DT2H48M5.4775807S'
  }
  dependsOn: [
    namespace
  ]
}

resource transformationSubscription 'Microsoft.ServiceBus/namespaces/topics/subscriptions@2017-04-01' = {
  parent: routingTopic
  name: transformationLogicAppSubscription
  location: location
  properties: {
    lockDuration: 'PT30S'
    requiresSession: true
    defaultMessageTimeToLive: 'P14D'
    deadLetteringOnMessageExpiration: false
    deadLetteringOnFilterEvaluationExceptions: false
    maxDeliveryCount: 10
    status: 'Active'
    enableBatchedOperations: false
    autoDeleteOnIdle: 'P10675199DT2H48M5.4775807S'
  }
  dependsOn: [
    namespace
  ]
}

resource backendSubscriptionRule 'Microsoft.ServiceBus/namespaces/topics/subscriptions/rules@2017-04-01' = {
  parent: backendSubscription
  name: 'RouteToBackendLogicApp'
  location: location
  properties: {
    filterType: 'SqlFilter'
    sqlFilter: {
      sqlExpression: 'Source=\'TransformationLogicApp\''
    }
  }
  dependsOn: [
    namespace
    routingTopic
  ]
}

resource clientSubscriptionRule 'Microsoft.ServiceBus/namespaces/topics/subscriptions/rules@2017-04-01' = {
  parent: clientSubscription
  name: 'RouteToClientLogicApp'
  location: location
  properties: {
    filterType: 'SqlFilter'
    sqlFilter: {
      sqlExpression: 'Source=\'BackendLogicApp\''
    }
  }
  dependsOn: [
    namespace
    routingTopic
  ]
}

resource transformationSubscriptionRule 'Microsoft.ServiceBus/namespaces/topics/subscriptions/rules@2017-04-01' = {
  parent: transformationSubscription
  name: 'RouteToTransformationLogicApp'
  location: location
  properties: {
    filterType: 'SqlFilter'
    sqlFilter: {
      sqlExpression: 'Source=\'ClientLogicApp\''
    }
  }
  dependsOn: [
    namespace
    routingTopic
  ]
}
