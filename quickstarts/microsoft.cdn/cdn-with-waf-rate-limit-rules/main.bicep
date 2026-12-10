@description('Name of the CDN WAF Policy')
param policyName string

@description('Name of the CDN Profile')
param profileName string

@description('Name of the CDN Endpoint')
param endpointName string

@description('Url of the origin')
param originUrl string

@description('The enforcement mode of the CDN WAF Policy')
@allowed([
  'Detection'
  'Prevention'
])
param policyMode string = 'Detection'

@description('Whether the CDN WAF Policy is enabled')
@allowed([
  'Enabled'
  'Disabled'
])
param enabledState string = 'Enabled'

@description('The redirect URL of the CDN WAF Policy')
param redirectUrl string = 'https://contoso.com/login'

@description('CDN SKU names')
@allowed([
  'Standard_Microsoft'
])
param CDNSku string = 'Standard_Microsoft'

@description('Location the CDN profile and endpoint.')
param location string = resourceGroup().location

resource policy 'Microsoft.Cdn/CdnWebApplicationFirewallPolicies@2020-09-01' = {
  name: policyName
  location: 'Global'
  sku: {
    name: CDNSku
  }
  properties: {
    policySettings: {
      enabledState: enabledState
      mode: policyMode
      defaultRedirectUrl: redirectUrl
    }
    rateLimitRules: {
      rules: [
        {
          name: 'BaseLimit'
          priority: 100
          enabledState: 'Enabled'
          rateLimitThreshold: 1000
          rateLimitDurationInMinutes: 1
          matchConditions: [
            {
              matchVariable: 'RequestMethod'
              operator: 'Any'
              negateCondition: false
            }
          ]
          action: 'Block'
        }
        {
          name: 'WriteLimit'
          priority: 50
          enabledState: 'Enabled'
          rateLimitThreshold: 100
          rateLimitDurationInMinutes: 1
          matchConditions: [
            {
              matchVariable: 'RequestMethod'
              operator: 'Equal'
              negateCondition: false
              matchValue: [
                'POST'
                'PUT'
                'PATCH'
              ]
            }
          ]
          action: 'Redirect'
        }
      ]
    }
  }
}

resource profile 'Microsoft.Cdn/profiles@2019-06-15-preview' = {
  name: profileName
  location: location
  sku: {
    name: CDNSku
  }
}

resource endpoints 'Microsoft.Cdn/profiles/endpoints@2019-06-15-preview' = {
  parent: profile
  location: location
  name: endpointName
  properties: {
    originHostHeader: originUrl
    isHttpAllowed: true
    isHttpsAllowed: true
    queryStringCachingBehavior: 'IgnoreQueryString'
    contentTypesToCompress: [
      'text/plain'
      'text/html'
      'text/css'
      'application/x-javascript'
      'text/javascript'
    ]
    isCompressionEnabled: true
    origins: [
      {
        name: 'origin1'
        properties: {
          hostName: originUrl
        }
      }
    ]
    webApplicationFirewallPolicyLink: {
      id: policy.id
    }
  }
}
