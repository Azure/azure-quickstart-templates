@description('The name of the Sentinel workspace where the automation rule will be deployed')
param existingWorkspaceName string

@description('The name of the automation rule that will be deployed')
param automationRuleName string

@description('The analytics rule GUID that is used in the triggering conditions. Feel free to remove the condition below if you don\'t need it.')
param existingRuleId string

var automationRuleGuid = uniqueString(automationRuleName)

resource workspace 'Microsoft.OperationalInsights/workspaces@2022-10-01' existing = {
  name: existingWorkspaceName
}

resource automationRule 'Microsoft.SecurityInsights/automationRules@2019-01-01-preview' = {
  scope: workspace
  name: automationRuleGuid
  properties: {
    displayName: automationRuleName
    order: 2
    triggeringLogic: {
      isEnabled: true
      expirationTimeUtc: null
      triggersOn: 'Incidents'
      triggersWhen: 'Created'
      conditions: [
        {
          conditionType: 'Property'
          conditionProperties: {
            propertyName: 'IncidentRelatedAnalyticRuleIds'
            operator: 'Contains'
            propertyValues: [
              resourceId(
                'Microsoft.OperationalInsights/workspaces/providers/alertRules',
                existingWorkspaceName,
                'Microsoft.SecurityInsights',
                existingRuleId
              )
            ]
          }
        }
        {
          conditionType: 'Property'
          conditionProperties: {
            propertyName: 'IncidentSeverity'
            operator: 'Equals'
            propertyValues: [
              'High'
            ]
          }
        }
        {
          conditionType: 'Property'
          conditionProperties: {
            propertyName: 'IncidentTactics'
            operator: 'Contains'
            propertyValues: [
              'InitialAccess'
              'Execution'
            ]
          }
        }
        {
          conditionType: 'Property'
          conditionProperties: {
            propertyName: 'IncidentTitle'
            operator: 'Contains'
            propertyValues: [
              'urgent'
            ]
          }
        }
      ]
    }
    actions: [
      {
        order: 2
        actionType: 'ModifyProperties'
        actionConfiguration: {
          status: 'Closed'
          classification: 'Undetermined'
          classificationReason: null
        }
      }
      {
        order: 3
        actionType: 'ModifyProperties'
        actionConfiguration: {
          labels: [
            {
              labelName: 'tag'
            }
          ]
        }
      }
    ]
  }
}
