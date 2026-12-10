@description('The name of the WAF policy')
param wafPolicyName string

@description('Describes if it is in detection mode or prevention mode at policy level.')
@allowed([
  'Detection'
  'Prevention'
])
param wafMode string = 'Detection'

@description('Defines rate limit duration. Default - 1 minute.')
param rateLimitDurationInMinutes int = 1

@description('Defines rate limit thresold.')
param rateLimitThreshold int

@description('Type of Action based on the match filter. Must be Allow, Block or Log.')
@allowed([
  'Allow'
  'Block'
  'Log'
])
param rateLimitAction string = 'Log'

@description('The operator to be matched.')
param ipMatch string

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
          enabledState: 'Enabled'
          priority: 1
          ruleType: 'RateLimitRule'
          rateLimitThreshold: rateLimitThreshold
          rateLimitDurationInMinutes: rateLimitDurationInMinutes
          matchConditions: [
            {
              matchVariable: 'RemoteAddr'
              operator: 'IPMatch'
              matchValue: [
                ipMatch
              ]
            }
          ]
          action: rateLimitAction
        }
      ]
    }
  }
}
