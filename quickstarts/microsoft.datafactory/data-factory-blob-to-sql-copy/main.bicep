@description('Name of the Azure storage account that contains the data to be copied.')
param storageAccountName string

@description('Key for the Azure storage account.')
@secure()
param storageAccountKey string

@description('Name of the blob container in the Azure Storage account.')
param sourceBlobContainer string

@description('Name of the blob in the container that has the data to be copied to Azure SQL Database table')
param sourceBlobName string

@description('Name of the Azure SQL Server that will hold the output/copied data.')
param sqlServerName string

@description('Name of the Azure SQL Database in the Azure SQL server.')
param databaseName string

@description('Name of the user that has access to the Azure SQL server.')
param sqlServerUserName string

@description('Password for the user.')
@secure()
param sqlServerPassword string

@description('Table in the Azure SQL Database that will hold the copied data.')
param targetSQLTable string

var dataFactoryName = 'AzureBlobToAzureSQLDatabaseDF${uniqueString(resourceGroup().id)}'
var azureSqlLinkedServiceName = 'AzureSqlLinkedService'
var azureStorageLinkedServiceName = 'AzureStorageLinkedService'
var blobInputDatasetName = 'BlobInputDataset'
var sqlOutputDatasetName = 'SQLOutputDataset'
var pipelineName = 'Blob2SQLPipeline'

resource dataFactory 'Microsoft.DataFactory/datafactories@2015-10-01' = {
  name: dataFactoryName
  location: 'West US'
}

resource linkedservices 'Microsoft.DataFactory/datafactories/linkedservices@2015-10-01' = {
  parent: dataFactory
  name: azureStorageLinkedServiceName
  properties: {
    type: 'AzureStorage'
    description: 'Azure Storage linked service'
    typeProperties: {
      connectionString: 'DefaultEndpointsProtocol=https;AccountName=${storageAccountName};AccountKey=${storageAccountKey}'
    }
  }
}

resource linkedservices2 'Microsoft.DataFactory/datafactories/linkedservices@2015-10-01' = {
  parent: dataFactory
  name: azureSqlLinkedServiceName
  properties: {
    type: 'AzureSqlDatabase'
    description: 'Azure SQL linked service'
    typeProperties: {
      connectionString: 'Server=tcp:${sqlServerName}.database.windows.net,1433;Database=${databaseName};User ID=${sqlServerUserName};Password=${sqlServerPassword};Trusted_Connection=False;Encrypt=True;Connection Timeout=30'
    }
  }
}

resource dataset 'Microsoft.DataFactory/datafactories/datasets@2015-10-01' = {
  parent: dataFactory
  name: blobInputDatasetName
  properties: {
    type: 'AzureBlob'
    linkedServiceName: azureStorageLinkedServiceName
    structure: [
      {
        name: 'Column0'
        type: 'string'
      }
      {
        name: 'Column1'
        type: 'string'
      }
    ]
    typeProperties: {
      folderPath: '${sourceBlobContainer}/'
      fileName: sourceBlobName
      format: {
        type: 'TextFormat'
        columnDelimiter: ','
      }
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

resource dataset2 'Microsoft.DataFactory/datafactories/datasets@2015-10-01' = {
  parent: dataFactory
  name: sqlOutputDatasetName
  properties: {
    type: 'AzureSqlTable'
    linkedServiceName: azureSqlLinkedServiceName
    structure: [
      {
        name: 'FirstName'
        type: 'string'
      }
      {
        name: 'LastName'
        type: 'string'
      }
    ]
    typeProperties: {
      tableName: targetSQLTable
    }
    availability: {
      frequency: 'Day'
      interval: 1
    }
  }
  dependsOn: [
    linkedservices2
  ]
}

resource datapipelines 'Microsoft.DataFactory/datafactories/dataPipelines@2015-10-01' = {
  parent: dataFactory
  name: pipelineName
  properties: {
    activities: [
      {
        name: 'CopyFromAzureBlobToAzureSQL'
        description: 'Copy data frm Azure blob to Azure SQL'
        type: 'Copy'
        inputs: [
          {
            name: blobInputDatasetName
          }
        ]
        outputs: [
          {
            name: sqlOutputDatasetName
          }
        ]
        typeProperties: {
          source: {
            type: 'BlobSource'
          }
          sink: {
            type: 'SqlSink'
            sqlWriterCleanupScript: '$$Text.Format(\'DELETE FROM {0}\', \'emp\')'
          }
          translator: {
            type: 'TabularTranslator'
            columnMappings: 'Column0:FirstName,Column1:LastName'
          }
        }
        Policy: {
          concurrency: 1
          executionPriorityOrder: 'NewestFirst'
          retry: 3
          timeout: '01:00:00'
        }
      }
    ]
    start: '2016-10-03T00:00:00Z'
    end: '2016-10-04T00:00:00Z'
  }
  dependsOn: [
    linkedservices
    linkedservices2
    dataset
    dataset2
  ]
}
