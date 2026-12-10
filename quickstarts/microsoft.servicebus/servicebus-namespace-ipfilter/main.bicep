@description('Name of the Service Bus namespace')
param serviceBusNamespaceName string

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

@description('location for Namespace')
param location string = resourceGroup().location

resource serviceBusNamespace 'Microsoft.ServiceBus/namespaces@2018-01-01-preview' = {
  name: serviceBusNamespaceName
  location: location
  sku: {
    name: 'Premium'
    tier: 'Premium'
  }
  properties: {}
}

resource iPFilterRules 'Microsoft.ServiceBus/namespaces/IPFilterRules@2018-01-01-preview' = {
  parent: serviceBusNamespace
  name: ipFilterRuleName
  properties: {
    FilterName: ipFilterRuleName
    Action: ipFilterAction
    IpMask: IpMask
  }
}
