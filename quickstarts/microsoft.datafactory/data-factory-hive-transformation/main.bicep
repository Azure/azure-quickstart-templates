@description('The resource group that contains your Azure storage account that contains the input/output data.')
param storageAccountResourceGroupName string

@description('Name of the Azure storage account that contains the input/output data.')
param storageAccountName string

@description('Key for the Azure storage account.')
@secure()
param storageAccountKey string

@description('Name of the blob container in the Azure Storage account.')
param blobContainer string

@description('The folder in the blob container that has the input file.')
param inputBlobFolder string

@description('Name of the input file/blob.')
param inputBlobName string

@description('The folder in the blob container that will hold the transformed data.')
param outputBlobFolder string

@description('The folder in the blob container that contains the Hive query file.')
param hiveScriptFolder string

@description('Name of the hive query (HQL) file.')
param hiveScriptFile string

@description('Location for all resources.')
param location string = resourceGroup().location

var dataFactoryName = 'HiveTransformDF${uniqueString(resourceGroup().id)}'
var azureStorageLinkedServiceName = 'AzureStorageLinkedService'
var hdInsightOnDemandLinkedServiceName = 'HDInsightOnDemandLinkedService'
var blobInputDatasetName = 'AzureBlobInput'
var blobOutputDatasetName = 'AzureBlobOutput'
var pipelineName = 'HiveTransformPipeline'

resource dataFactory 'Microsoft.DataFactory/datafactories@2015-10-01' = {
  name: dataFactoryName
  location: location
}

resource azureStorageLinkedService 'Microsoft.DataFactory/datafactories/linkedservices@2015-10-01' = {
  parent: dataFactory
  name: '${azureStorageLinkedServiceName}'
  properties: {
    type: 'AzureStorage'
    description: 'Azure Storage linked service'
    typeProperties: {
      connectionString: 'DefaultEndpointsProtocol=https;AccountName=${storageAccountName};AccountKey=${storageAccountKey}'
    }
  }
}

resource hdInsightOnDemandLinkedService 'Microsoft.DataFactory/datafactories/linkedservices@2015-10-01' = {
  parent: dataFactory
  name: '${hdInsightOnDemandLinkedServiceName}'
  properties: {
    type: 'HDInsightOnDemand'
    typeProperties: {
      clusterSize: 1
      version: '3.2'
      timeToLive: '00:05:00'
      osType: 'windows'
      linkedServiceName: azureStorageLinkedServiceName
    }
  }
  dependsOn: [
    azureStorageLinkedService
  ]
}

resource blobInputDataset 'Microsoft.DataFactory/datafactories/datasets@2015-10-01' = {
  parent: dataFactory
  name: '${blobInputDatasetName}'
  properties: {
    type: 'AzureBlob'
    linkedServiceName: azureStorageLinkedServiceName
    typeProperties: {
      fileName: inputBlobName
      folderPath: '${blobContainer}/${inputBlobFolder}'
      format: {
        type: 'TextFormat'
        columnDelimiter: ','
      }
    }
    availability: {
      frequency: 'Month'
      interval: 1
    }
    external: true
  }
  dependsOn: [
    azureStorageLinkedService
  ]
}

resource blobOutputDataset 'Microsoft.DataFactory/datafactories/datasets@2015-10-01' = {
  parent: dataFactory
  name: '${blobOutputDatasetName}'
  properties: {
    type: 'AzureBlob'
    linkedServiceName: azureStorageLinkedServiceName
    typeProperties: {
      folderPath: '${blobContainer}/${outputBlobFolder}'
      format: {
        type: 'TextFormat'
        columnDelimiter: ','
      }
    }
    availability: {
      frequency: 'Month'
      interval: 1
    }
  }
  dependsOn: [
    azureStorageLinkedService
  ]
}

resource pipeline 'Microsoft.DataFactory/datafactories/datapipelines@2015-10-01' = {
  parent: dataFactory
  name: '${pipelineName}'
  properties: {
    description: 'Pipeline that transforms data using Hive script.'
    activities: [
      {
        type: 'HDInsightHive'
        typeProperties: {
          scriptPath: '${blobContainer}/${hiveScriptFolder}/${hiveScriptFile}'
          scriptLinkedService: azureStorageLinkedServiceName
          defines: {
            inputtable: concat(
              replace(
                reference(
                  resourceId(storageAccountResourceGroupName, 'Microsoft.Storage/storageAccounts/', storageAccountName),
                  '2016-01-01'
                ).primaryEndpoints.blob,
                'https://',
                'wasb://${blobContainer}@'
              ),
              inputBlobFolder
            )
            partitionedtable: concat(
              replace(
                reference(
                  resourceId(storageAccountResourceGroupName, 'Microsoft.Storage/storageAccounts/', storageAccountName),
                  '2016-01-01'
                ).primaryEndpoints.blob,
                'https://',
                'wasb://${blobContainer}@'
              ),
              outputBlobFolder
            )
          }
        }
        inputs: [
          {
            name: blobInputDatasetName
          }
        ]
        outputs: [
          {
            name: blobOutputDatasetName
          }
        ]
        policy: {
          concurrency: 1
          retry: 2
        }
        scheduler: {
          frequency: 'Month'
          interval: 1
        }
        name: 'RunSampleHiveActivity'
        linkedServiceName: hdInsightOnDemandLinkedServiceName
      }
    ]
    start: '2016-09-01T00:00:00Z'
    end: '2016-09-02T00:00:00Z'
    isPaused: false
  }
  dependsOn: [
    azureStorageLinkedService
    hdInsightOnDemandLinkedService
    blobInputDataset
    blobOutputDataset
  ]
}
