@description('Name of the Azure Relay namespace')
param namespaceName string

@description('Name of the Namespace AuthorizationRule')
param namespaceAuthorizationRuleName string

@description('Name of the HybridConnection')
param hybridConnectionName string

@description('Name of the HybridConnection AuthorizationRule')
param hybridConnectionAuthorizationRuleName string

@description('Location for all resources.')
param location string = resourceGroup().location

var location_var = location
var apiVersion = '2017-04-01'
var namespaceAuthRuleName = '${namespaceName}/${namespaceAuthorizationRuleName}'

resource namespace 'Microsoft.Relay/Namespaces@2018-01-01-preview' = {
  name: namespaceName
  location: location_var
  kind: 'Relay'
}

resource namespaceName_hybridConnection 'Microsoft.Relay/Namespaces/HybridConnections@2017-04-01' = {
  parent: namespace
  name: '${hybridConnectionName}'
  properties: {
    requiresClientAuthorization: 'true'
    userMetadata: 'Meta Data supplied by user hybridConnections'
  }
}

resource namespaceName_hybridConnectionName_hybridConnectionAuthorizationRule 'Microsoft.Relay/Namespaces/HybridConnections/authorizationRules@2017-04-01' = {
  parent: namespaceName_hybridConnection
  name: hybridConnectionAuthorizationRuleName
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
