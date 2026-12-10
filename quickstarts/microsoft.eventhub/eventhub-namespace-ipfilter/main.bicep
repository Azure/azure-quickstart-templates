@description('Name of the Event Hubs namespace')
param eventhubNamespaceName string

@description('Name of the Authorization rule')
param ipFilterRuleName string

@description('IP Filter Action')
@allowed([
  'Reject'
  'Accept'
])
param ipFilterAction string = 'Accept'

@description('IP Mask')
param IpMask string = '10.0.1.0/32'

@description('Location for Namespace')
param location string = resourceGroup().location

resource eventhubNamespace 'Microsoft.EventHub/namespaces@2018-01-01-preview' = {
  name: eventhubNamespaceName
  location: location
  sku: {
    name: 'Standard'
    tier: 'Standard'
  }
  properties: {}
}

resource iPFilterRules 'Microsoft.EventHub/namespaces/IPFilterRules@2018-01-01-preview' = {
  parent: eventhubNamespace
  name: ipFilterRuleName
  properties: {
    FilterName: ipFilterRuleName
    Action: ipFilterAction
    IpMask: IpMask
  }
}
