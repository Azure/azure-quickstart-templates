param alertRuleName string
param alertRuleDescription string
param alertSeverity int
param alertEvaluationFrequency string
param alertAggregationGranularity string
param MSIName string
param resourceGroupName string
param location string
param LatestRPAgeThresholdInDays string

var msiArmId = '/subscriptions/${subscription().subscriptionId}/resourceGroups/${resourceGroupName}/providers/Microsoft.ManagedIdentity/userAssignedIdentities/${MSIName}'
var subscriptionArmId = '/subscriptions/${subscription().subscriptionId}'
var LatestRPAgeThresholdInDaysToMinutes = (int(LatestRPAgeThresholdInDays) * 1440)
var argQuery = 'arg("").RecoveryServicesResources\n//| project type, id, properties\n| where type == "microsoft.azurebusinesscontinuity/unifiedprotecteditems"\n| project\n    id,\n    latestRecoveryPointPrimary = todatetime(parse_json(properties).primaryRegionProtectionDetails.latestRecoveryPoint.propertyValue),\n    dataSourceType =  tostring(parse_json(properties).dataSourceInformation.dataSourceType),\n    protectionStatusInPrimaryRegion = tostring(parse_json(properties).protectionStatusInPrimaryRegion)\n|where protectionStatusInPrimaryRegion != "NotProtected"\n| extend currentTime = now()\n| extend currentTimeSpan = totimespan(currentTime)\n| extend latestRecoveryPointPrimaryTimeSpan = totimespan(latestRecoveryPointPrimary)\n| extend TimeSpanDiff = currentTimeSpan - latestRecoveryPointPrimaryTimeSpan\n| extend dayValueExists = split(TimeSpanDiff, ".", 2)\n| extend dayValue = split(TimeSpanDiff, ".", 0)\n| extend day = toint(iff((dayValueExists != ""), dayValue[0], "0"))\n| extend nonDayTime = iff((dayValueExists != ""), split(TimeSpanDiff, ".", 1)[0], split(TimeSpanDiff, ".", 0)[0])\n| extend hour = toint(split(nonDayTime, ":", 0)[0])\n| extend min = toint(split(nonDayTime, ":", 1)[0])\n| extend sec = toint(split(nonDayTime, ":", 2)[0])\n| extend totalMinutes = (((day * 24) + hour) * 60) + min\n| extend latestRPAge = iff((totalMinutes > @#LatestRPAgeThresholdInDaysToMinutes#@), 1, 0)\n| project\n    currentTime,\n    latestRecoveryPointPrimary,\n    TimeSpanDiff,\n    totalMinutes,\n    latestRPAge,\n    dataSourceType,\n    day,\n    hour,\n    min,\n    sec,\n    id\n'

resource alertRule 'microsoft.insights/scheduledqueryrules@2023-03-15-preview' = {
  name: alertRuleName
  location: location
  identity: {
    type: 'UserAssigned'
    userAssignedIdentities: {
      '${msiArmId}': {}
    }
  }
  properties: {
    displayName: alertRuleName
    description: alertRuleDescription
    severity: alertSeverity
    enabled: true
    evaluationFrequency: alertEvaluationFrequency
    scopes: [
      subscriptionArmId
    ]
    windowSize: alertAggregationGranularity
    criteria: {
      allOf: [
        {
          query: replace(
            argQuery,
            '@#LatestRPAgeThresholdInDaysToMinutes#@',
            string(LatestRPAgeThresholdInDaysToMinutes)
          )
          timeAggregation: 'Maximum'
          metricMeasureColumn: 'latestRPAge'
          dimensions: [
            {
              name: 'dataSourceType'
              operator: 'Include'
              values: [
                '*'
              ]
            }
          ]
          resourceIdColumn: 'id'
          operator: 'GreaterThanOrEqual'
          threshold: 1
          failingPeriods: {
            numberOfEvaluationPeriods: 1
            minFailingPeriodsToAlert: 1
          }
        }
      ]
    }
    autoMitigate: false
  }
}
