targetScope = 'subscription'

@description('The resource group name where MSI and alert will be created')
param resourceGroupName string = 'rg-sample-alert'

@description('Name of the alert rule to be created for recovery point availability.')
param alertRuleName string = 'ABCRecoveryPointAvailabilityAlert'

@description('Description of the alert rule to be created for recovery point availability.')
param alertRuleDescription string = 'Alert rule to be fired if the age of the latest recovery point is more than the time in days provided by the user.'

@description('Severity of alert {0 - Critical, 1 - Error, 2 - Warning, 3 - Informational, 4 - Verbose}')
@allowed([
  0
  1
  2
  3
  4
])
param alertSeverity int = 3

@description('The interval over which datapoints are grouped by the aggregation type represented in ISO 8601 duration format. Please ensure this value is more or equal to alertEvaluationFrequency.')
@allowed([
  'P1D'
  'P2D'
])
param alertAggregationGranularity string = 'P1D'

@description('How often the metric alert is evaluated represented in ISO 8601 duration format. Please ensure that this value is less or equal to alertAggregationGranularity.')
@allowed([
  'PT6H'
  'P1D'
])
param alertEvaluationFrequency string = 'PT6H'

@description('Add latest recovery point age limit in days. If current time minus latest recovery point exceeds this value then an alert will be generated.')
param LatestRPAgeThresholdInDays string = '2'

@description('Name of the user-assigned managed identity (MSI) to associate with the alert rule. The template assigns the MSI reader access to the subscription so that the alert rule has access to query the required protected items and latest recovery point details.')
@minLength(3)
@maxLength(128)
param MSIName string = 'ABCAlertsMSI'

@description('Specify whether you are using an existing managed identity or creating a new managed identity for the alert rule.')
@allowed([
  'new'
  'existing'
])
param newOrExistingMSI string

@description('RoleDefinition Id for the role assignment to MSI - Default is for reader role. Please add a different role definition id for another role.')
param roleDefinitionId string = 'acdd72a7-3385-48ef-bd42-f606fba81ae7'

var msiCreationTemplateName = 'MSI-creation-template'
var msiRoleAssignmentTemplateName = 'MSI-role-assignment-template'
var alertRuleCreationTemplateName = 'Alert-rule-creation-template'

module msiCreationTemplate './nested_msiCreationTemplate.bicep' = if (newOrExistingMSI == 'new') {
  name: msiCreationTemplateName
  scope: resourceGroup(resourceGroupName)
  params: {
    MSIName: MSIName
    location: deployment().location
  }
}

module msiRoleAssignmentTemplate './nested_msiRoleAssignmentTemplate.bicep' = if (newOrExistingMSI == 'new') {
  name: msiRoleAssignmentTemplateName
  params: {
    roleDefinitionId: roleDefinitionId
    MSIName: MSIName
    resourceGroupName: resourceGroupName
  }
  dependsOn: [
    msiCreationTemplate
  ]
}

module alertRuleCreationTemplate './nested_alertRuleCreationTemplate.bicep' = {
  name: alertRuleCreationTemplateName
  scope: resourceGroup(resourceGroupName)
  params: {
    alertRuleName: alertRuleName
    alertRuleDescription: alertRuleDescription
    alertSeverity: alertSeverity
    alertEvaluationFrequency: alertEvaluationFrequency
    alertAggregationGranularity: alertAggregationGranularity
    MSIName: MSIName
    resourceGroupName: resourceGroupName
    location: deployment().location
    LatestRPAgeThresholdInDays: LatestRPAgeThresholdInDays
  }
  dependsOn: [
    msiRoleAssignmentTemplate
  ]
}
