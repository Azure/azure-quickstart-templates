@description('Name of the exiting Storage Account to archieve captures')
param existingStorageAcctResourceId string

@description('Name of the EventHub namespace')
param eventHubNamespaceName string

@description('The messaging tier for service Bus namespace')
@allowed([
  'Basic'
  'Standard'
])
param eventhubSku string = 'Standard'

@description('MessagingUnits for premium namespace')
@allowed([
  1
  2
  4
])
param skuCapacity int = 1

@description('Enable or disable AutoInflate')
@allowed([
  'True'
  'False'
])
param isAutoInflateEnabled string = 'True'

@description('Upper limit of throughput units when AutoInflate is enabled, vaule should be within 0 to 20 throughput units.')
@minValue(0)
@maxValue(20)
param maximumThroughputUnits int = 10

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

@description('Enable or disable the Capture feature for your Event Hub')
param captureEnabled bool = true

@description('The encoding format Eventhub capture serializes the EventData when archiving to your storage')
@allowed([
  'Avro'
])
param captureEncodingFormat string = 'Avro'

@description('the time window in seconds for the archival')
@minValue(60)
@maxValue(900)
param captureTime int = 300

@description('the size window in bytes for evetn hub capture')
@minValue(10485760)
@maxValue(524288000)
param captureSize int = 314572800

@description('Your existing storage container that you want the blobs archived in')
param blobContainerName string

@description('A Capture Name Format must contain {Namespace}, {EventHub}, {PartitionId}, {Year}, {Month}, {Day}, {Hour}, {Minute} and {Second} fields. These can be arranged in any order with or without delimeters. E.g.  Prod_{EventHub}/{Namespace}\\{PartitionId}_{Year}_{Month}/{Day}/{Hour}/{Minute}/{Second}')
param captureNameFormat string = '{Namespace}/{EventHub}/{PartitionId}/{Year}/{Month}/{Day}/{Hour}/{Minute}/{Second}'

@description('Location for all resources.')
param location string = resourceGroup().location

var defaultSASKeyName = 'RootManageSharedAccessKey'
var authRuleResourceId = resourceId(
  'Microsoft.EventHub/namespaces/authorizationRules',
  eventHubNamespaceName,
  defaultSASKeyName
)

resource eventHubNamespace 'Microsoft.EventHub/Namespaces@2018-01-01-preview' = {
  name: eventHubNamespaceName
  location: location
  sku: {
    name: eventhubSku
    tier: eventhubSku
    capacity: skuCapacity
  }
  tags: {
    tag1: 'value1'
    tag2: 'value2'
  }
  properties: {
    isAutoInflateEnabled: isAutoInflateEnabled
    maximumThroughputUnits: maximumThroughputUnits
  }
}

resource eventhubs 'Microsoft.EventHub/Namespaces/eventhubs@2017-04-01' = {
  parent: eventHubNamespace
  name: eventHubName
  properties: {
    messageRetentionInDays: messageRetentionInDays
    partitionCount: partitionCount
    captureDescription: {
      enabled: captureEnabled
      skipEmptyArchives: false
      encoding: captureEncodingFormat
      intervalInSeconds: captureTime
      sizeLimitInBytes: captureSize
      destination: {
        name: 'EventHubArchive.AzureBlockBlob'
        properties: {
          storageAccountResourceId: existingStorageAcctResourceId
          blobContainer: blobContainerName
          archiveNameFormat: captureNameFormat
        }
      }
    }
  }
}

output authRuleResourceId string = authRuleResourceId
