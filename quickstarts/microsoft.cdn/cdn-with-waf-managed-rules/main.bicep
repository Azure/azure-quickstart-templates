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
      enabledState: 'Enabled'
      mode: policyMode
    }
    managedRules: {
      managedRuleSets: [
        {
          ruleSetType: 'DefaultRuleSet'
          ruleSetVersion: '1.0'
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
