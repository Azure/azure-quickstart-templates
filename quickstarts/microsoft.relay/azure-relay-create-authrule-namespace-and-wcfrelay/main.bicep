@description('Name of the Azure Relay namespace')
param namespaceName string

@description('Name of the Namespace AuthorizationRule')
param namespaceAuthorizationRuleName string

@description('Name of the WcfRelay')
param wcfrelayName string

@description('WCF Relay Type. It could be any of the types: NetTcp/Http')
@allowed([
  'NetTcp'
  'Http'
])
param wcfRelayType string

@description('Name of the WcfRelay AuthorizationRule')
param wcfrelayAuthorizationRuleName string

@description('Location for all resources.')
param location string = resourceGroup().location

var location_var = location
var apiVersion = '2017-04-01'
var namespaceAuthRuleName = '${namespaceName}/${namespaceAuthorizationRuleName}'

resource namespace 'Microsoft.Relay/Namespaces@2018-01-01-preview' = {
  name: namespaceName
  location: location_var
  sku: {
    name: 'Standard'
  }
  properties: {}
}

resource namespaceName_wcfrelay 'Microsoft.Relay/Namespaces/WcfRelays@2017-04-01' = {
  parent: namespace
  name: '${wcfrelayName}'
  properties: {
    relayType: wcfRelayType
    requiresClientAuthorization: 'false'
    requiresTransportSecurity: 'false'
    userMetadata: 'Meta Data supplied by user for wcfRelays'
  }
}

resource namespaceName_wcfrelayName_wcfrelayAuthorizationRule 'Microsoft.Relay/Namespaces/WcfRelays/authorizationRules@2017-04-01' = {
  parent: namespaceName_wcfrelay
  name: wcfrelayAuthorizationRuleName
  properties: {
    Rights: [
      'Listen'
    ]
  }
}

resource namespaceAuthRule 'Microsoft.Relay/namespaces/authorizationRules@2017-04-01' = {
  name: namespaceAuthRuleName
  properties: {
    Rights: [
      'Send'
    ]
  }
  dependsOn: [
    namespace
  ]
}
