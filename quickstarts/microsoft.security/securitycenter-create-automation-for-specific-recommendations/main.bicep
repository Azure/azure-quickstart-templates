@minLength(3)
@maxLength(24)
param automationName string

@description('Location for the automation')
param location string = resourceGroup().location

@minLength(3)
param logicAppName string

@minLength(3)
param logicAppResourceGroupName string

@description('The Azure resource GUID id of the subscription')
param subscriptionId string = subscription().subscriptionId

@description('The object used for deploying the automation')
param assessmentSettings object

var automationDescription = 'automation description for subscription {0}'
var scopeDescription = 'automation scope for subscription {0}'

resource automation 'Microsoft.Security/automations@2019-01-01-preview' = {
  name: automationName
  location: location
  properties: {
    description: format(automationDescription, '{0}', subscriptionId)
    isEnabled: true
    actions: [
      {
        actionType: 'LogicApp'
        logicAppResourceId: resourceId('Microsoft.Logic/workflows', logicAppName)
        uri: listCallbackURL(
          resourceId(subscriptionId, logicAppResourceGroupName, 'Microsoft.Logic/workflows/triggers', logicAppName, 'manual'),
          '2019-05-01'
        ).value
      }
    ]
    scopes: [
      {
        description: format(scopeDescription, '{0}', subscriptionId)
        scopePath: subscription().id
      }
    ]
    sources: [
      {
        eventSource: 'Assessments'
        eventVersionType: 'Api'
        ruleSets: [
          for item in assessmentSettings.assessmentSeverityMapping: {
            rules: [
              {
                propertyJPath: item.jpath
                propertyType: 'string'
                expectedValue: item.assessmentName
                operator: item.operator
              }
              {
                propertyJPath: 'properties.status.code'
                propertyType: 'string'
                expectedValue: item.state
                operator: 'Contains'
              }
            ]
          }
        ]
      }
    ]
  }
}
