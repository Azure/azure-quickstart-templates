@description('The name of the WAF policy')
param wafPolicyName string

@description('Describes if it is in detection mode or prevention mode at policy level.')
@allowed([
  'Detection'
  'Prevention'
])
param wafMode string = 'Detection'

@description('Type of Action based on the match filter. Must be Allow, Block or Log.')
@allowed([
  'Allow'
  'Block'
  'Log'
])
param IPfilteringAction string

@description('The operator to be matched.')
param IPMatch string

var wafLocation = 'global'

resource wafPolicy 'Microsoft.Network/FrontDoorWebApplicationFirewallPolicies@2019-03-01' = {
  name: wafPolicyName
  location: wafLocation
  properties: {
    policySettings: {
      mode: wafMode
      enabledState: 'Enabled'
    }
    customRules: {
      rules: [
        {
          name: 'Rule1'
          priority: 1
          enabledState: 'Enabled'
          ruleType: 'MatchRule'
          matchConditions: [
            {
              matchVariable: 'RemoteAddr'
              operator: 'IPMatch'
              matchValue: [
                IPMatch
              ]
            }
          ]
          action: IPfilteringAction
        }
      ]
    }
  }
}
