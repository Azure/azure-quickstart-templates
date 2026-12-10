@description('Name of the Azure Relay namespace')
param namespaceName string

@description('Name of the WCF Relay')
param wcfRelayName string

@description('WCF Relay Type. It could be any of the types: NetTcp/Http')
@allowed([
  'NetTcp'
  'Http'
])
param wcfRelayType string

@description('Name of the HybridConnection')
param hybridConnectionName string

@description('Location for all resources.')
param location string = resourceGroup().location

resource namespace 'Microsoft.Relay/Namespaces@2017-04-01' = {
  name: namespaceName
  location: location
  sku: {
    name: 'Standard'
  }
  properties: {}
}

resource wcfRelays 'Microsoft.Relay/Namespaces/wcfRelays@2017-04-01' = {
  parent: namespace
  name: wcfRelayName
  properties: {
    relayType: wcfRelayType
    requiresClientAuthorization: 'false'
    requiresTransportSecurity: 'false'
    userMetadata: 'Meta Data supplied by user for wcfRelays'
  }
}

resource hybridConnections 'Microsoft.Relay/Namespaces/HybridConnections@2017-04-01' = {
  parent: namespace
  name: hybridConnectionName
  properties: {
    requiresClientAuthorization: 'true'
    userMetadata: 'Meta Data supplied by user hybridConnections'
  }
}
