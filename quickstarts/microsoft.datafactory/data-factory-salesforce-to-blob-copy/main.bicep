@description('Name of the Azure Storage')
param storageAccountName string

@description('Key associated with the corresponding Azure Storage')
@secure()
param storageAccountKey string

@description('User Name associated with Salesforce account')
param SfUserName string

@description('Password associated with the corresponding Salesforce account')
@secure()
param SfPassword string

@description('Password associated with the corresponding Salesforce account')
@secure()
param SfSecurityToken string

@description('Salesforce Object from where to copy the data from')
param SfTable string

@description('Location for all resources.')
param location string = resourceGroup().location

var dataFactoryName = 'SalesforceToAzureBlobDF${uniqueString(resourceGroup().id)}'
var SfLinkedServiceName = 'SflLinkedService'
var storageLinkedServiceName = 'StorageLinkedService'
var SfDataset = 'SfDataset'
var StorageDataset = 'StorageContainerDataset'
var PipelineName = 'SftoBlobsCopyPipeline'

resource dataFactory 'Microsoft.DataFactory/factories@2018-06-01' = {
  name: dataFactoryName
  location: location
}

resource linkedservices 'Microsoft.DataFactory/factories/linkedservices@2018-06-01' = {
  parent: dataFactory
  name: SfLinkedServiceName
  properties: {
    type: 'Salesforce'
    description: 'SalesForce Linked Service'
    typeProperties: {
      username: SfUserName
      password: SfPassword
      securityToken: SfSecurityToken
    }
  }
}

resource linkedservices2 'Microsoft.DataFactory/factories/linkedservices@2018-06-01' = {
  parent: dataFactory
  name: storageLinkedServiceName
  properties: {
    type: 'AzureStorage'
    description: 'Azure Blobs Storage Linked Service'
    typeProperties: {
      connectionString: 'DefaultEndpointsProtocol=https;AccountName=${storageAccountName};AccountKey=${storageAccountKey}'
    }
  }
}

resource dataset 'Microsoft.DataFactory/factories/datasets@2018-06-01' = {
  parent: dataFactory
  name: SfDataset
  properties: {
    type: 'RelationalTable'
    linkedServiceName: SfLinkedServiceName
    typeProperties: {
      tableName: SfTable
    }
    availability: {
      frequency: 'Day'
      interval: 1
    }
    external: true
  }
  dependsOn: [
    linkedservices
  ]
}

resource dataset2 'Microsoft.DataFactory/factories/datasets@2018-06-01' = {
  parent: dataFactory
  name: StorageDataset
  properties: {
    type: 'AzureBlob'
    linkedServiceName: storageLinkedServiceName
    typeProperties: {
      folderPath: 'datafromsftable/{Year}/{Month}/{Day}/Data.csv'
      partitionedBy: [
        {
          name: 'Year'
          value: {
            type: 'DateTime'
            date: 'SliceStart'
            format: 'yyyy'
          }
        }
        {
          name: 'Month'
          value: {
            type: 'DateTime'
            date: 'SliceStart'
            format: '%M'
          }
        }
        {
          name: 'Day'
          value: {
            type: 'DateTime'
            date: 'SliceStart'
            format: '%d'
          }
        }
      ]
      format: {
        type: 'TextFormat'
      }
    }
    availability: {
      frequency: 'Day'
      interval: 1
    }
    external: false
  }
  dependsOn: [
    linkedservices2
  ]
}

resource pipelines 'Microsoft.DataFactory/factories/pipelines@2018-06-01' = {
  parent: dataFactory
  name: PipelineName
  properties: {
    description: 'Pipeline to copy data from SF Object to Azure Blobs'
    activities: [
      {
        name: 'SftoBlobsCopyActivity'
        description: 'Copies data from SF Table to Azure Blobs'
        type: 'Copy'
        inputs: [
          {
            name: SfDataset
          }
        ]
        outputs: [
          {
            name: StorageDataset
          }
        ]
        typeProperties: {
          source: {
            type: 'RelationalSource'
          }
          sink: {
            type: 'BlobSink'
          }
        }
        Policy: {
          retry: 3
          timeout: '00:30:00'
        }
      }
    ]
    start: '2016-10-01T00:00:00Z'
    end: '2016-10-01T00:00:00Z'
  }
  dependsOn: [
    linkedservices2
    linkedservices
    dataset
    dataset2
  ]
}
