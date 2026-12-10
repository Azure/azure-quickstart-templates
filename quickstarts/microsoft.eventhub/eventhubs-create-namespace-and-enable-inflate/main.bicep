@description('Name of the EventHub namespace ')
param namespaceName string

@description('Enable or disable AutoInflate')
@allowed([
  'True'
  'False'
])
param isAutoInflateEnabled string = 'True'

@description('Enable or disable AutoInflate')
@minValue(0)
@maxValue(20)
param maximumThroughputUnits int = 0

@description('Name of the Event Hub')
param eventHubName string

@description('How long to retain the data in Event Hub')
@minValue(1)
@maxValue(7)
param messageRetentionInDays int = 1

@description('Number of partitions chosen')
@minValue(2)
@maxValue(32)
param partitionCount int = 4

@description('Location for all resources.')
param location string = resourceGroup().location

resource namespace 'Microsoft.EventHub/namespaces@2018-01-01-preview' = {
  name: namespaceName
  location: location
  sku: {
    name: 'Standard'
    tier: 'Standard'
  }
  properties: {
    isAutoInflateEnabled: isAutoInflateEnabled
    maximumThroughputUnits: maximumThroughputUnits
  }
}

resource eventhubs 'Microsoft.EventHub/namespaces/eventhubs@2017-04-01' = {
  parent: namespace
  name: eventHubName
  properties: {
    messageRetentionInDays: messageRetentionInDays
    partitionCount: partitionCount
  }
}
