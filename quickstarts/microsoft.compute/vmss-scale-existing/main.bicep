@description('Naming infix of existing VM Scale Set.')
param namingInfix string

@description('Default location')
param location string = resourceGroup().location

resource autoscalewad 'Microsoft.Insights/autoscaleSettings@2015-04-01' = {
  name: 'autoscalewad'
  location: location
  properties: {
    name: 'autoscalewad'
    targetResourceUri: resourceId('Microsoft.Compute/virtualMachineScaleSets/', namingInfix)
    enabled: true
    profiles: [
      {
        name: 'Profile1'
        capacity: {
          minimum: '1'
          maximum: '10'
          default: '1'
        }
        rules: [
          {
            metricTrigger: {
              metricName: 'Percentage CPU'
              metricResourceUri: resourceId('Microsoft.Compute/virtualMachineScaleSets/', namingInfix)
              timeGrain: 'PT1M'
              statistic: 'Average'
              timeWindow: 'PT5M'
              timeAggregation: 'Average'
              operator: 'GreaterThan'
              threshold: 60
            }
            scaleAction: {
              direction: 'Increase'
              type: 'ChangeCount'
              value: '3'
              cooldown: 'PT1M'
            }
          }
          {
            metricTrigger: {
              metricName: 'Percentage CPU'
              metricResourceUri: resourceId('Microsoft.Compute/virtualMachineScaleSets/', namingInfix)
              timeGrain: 'PT1M'
              statistic: 'Average'
              timeWindow: 'PT5M'
              timeAggregation: 'Average'
              operator: 'LessThan'
              threshold: 30
            }
            scaleAction: {
              direction: 'Decrease'
              type: 'ChangeCount'
              value: '1'
              cooldown: 'PT5M'
            }
          }
        ]
      }
    ]
  }
}
