@description('The name of the WAF policy')
param wafPolicyName string

@description('Type of Action based on the match filter. Must be Allow, Block or Log.')
@allowed([
  'Allow'
  'Block'
  'Log'
])
param GeofilteringAction string

@description('The geographical region to be matched based on ISO 3166-1 alpha-2')
param GeoMatch string

@description('Describes if it is in detection mode or prevention mode at policy level.')
@allowed([
  'Detection'
  'Prevention'
])
param wafMode string = 'Detection'

var wafLocation = 'global'

resource wafPolicy 'Microsoft.Network/FrontDoorWebApplicationFirewallPolicies@2020-11-01' = {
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
          ruleType: 'MatchRule'
          matchConditions: [
            {
              matchVariable: 'RemoteAddr'
              operator: 'GeoMatch'
              matchValue: [
                GeoMatch
              ]
            }
          ]
          action: GeofilteringAction
        }
      ]
    }
  }
}
