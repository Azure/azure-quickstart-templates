@description('Name of the data factory. Must be globally unique.')
param dataFactoryName string = uniqueString(resourceGroup().id)

@description('Location of the data factory.')
param location string = resourceGroup().location

@description('Resource ID of Source Azure Storage account.')
param storageAccountResourceId string

@description('Name of the blob container in the Azure Storage account.')
param blobContainer string

@description('The folder in the blob container that has the input file.')
param inputBlobFolder string

@description('Name of the input file/blob.')
param inputBlobName string

@description('Resource ID of target Azure Database for PostgreSQL Server.')
param postgreSqlResourceId string

@description('UserName of the target Azure Database for PostgreSQL Server.')
param postgreSqlUserName string

@description('Password of the target Azure Database for PostgreSQL Server.')
@secure()
param postgreSqlPassword string

@description('Name of the target database in the Azure Database for PostgreSQL.')
param postgreSqlDatabase string = 'postgres'

@description('Name of the target table in the Azure Database for PostgreSQL.')
param postgreSqlTableName string

var azureStorageLinkedServiceName = 'Tutorial2-AzureStorageLinkedService'
var azurePostgreSqlDatabaseLinkedServiceName = 'Tutorial2-AzurePostgreSqlDatabaseLinkedService'
var inputDatasetName = 'Tutorial2_InputBlobDataset'
var outputDatasetName = 'Tutorial2_OutputPostgreSqlDataset'
var pipelineName = 'Tutorial2-CopyFromBlobToPostgreSqlPipeline'

resource dataFactory 'Microsoft.DataFactory/factories@2018-06-01' = {
  name: dataFactoryName
  location: location
  properties: {}
}

resource dataFactoryName_azureStorageLinkedService 'Microsoft.DataFactory/factories/linkedservices@2018-06-01' = {
  parent: dataFactory
  name: '${azureStorageLinkedServiceName}'
  properties: {
    type: 'AzureStorage'
    description: 'Azure Storage linked service'
    typeProperties: {
      connectionString: {
        value: 'DefaultEndpointsProtocol=https;AccountName=${split(split(reference(storageAccountResourceId,'2019-04-01').primaryEndpoints.blob,'/')[2],'.')[0]};AccountKey=${listKeys(storageAccountResourceId,'2019-04-01').keys[0].value}'
        type: 'SecureString'
      }
    }
  }
}

resource dataFactoryName_azurePostgreSqlDatabaseLinkedService 'Microsoft.DataFactory/factories/linkedservices@2018-06-01' = {
  parent: dataFactory
  name: '${azurePostgreSqlDatabaseLinkedServiceName}'
  properties: {
    type: 'AzurePostgreSql'
    description: 'Azure Database for PostgreSQL linked service'
    typeProperties: {
      connectionString: {
        value: 'Server=${reference(postgreSqlResourceId,'2017-12-01').fullyQualifiedDomainName};Port=5432;Database=${postgreSqlDatabase};UID=${postgreSqlUserName};Password=${postgreSqlPassword};SSL Mode=Require'
        type: 'SecureString'
      }
    }
  }
}

resource dataFactoryName_inputDataset 'Microsoft.DataFactory/factories/datasets@2018-06-01' = {
  parent: dataFactory
  name: '${inputDatasetName}'
  properties: {
    type: 'AzureBlob'
    structure: [
      {
        name: 'firstname'
        type: 'string'
      }
      {
        name: 'lastname'
        type: 'string'
      }
    ]
    typeProperties: {
      format: {
        type: 'TextFormat'
        columnDelimiter: ','
        nullValue: '\\N'
        treatEmptyAsNull: false
        firstRowAsHeader: false
      }
      folderPath: '${blobContainer}/${inputBlobFolder}/'
      fileName: inputBlobName
    }
    linkedServiceName: {
      referenceName: azureStorageLinkedServiceName
      type: 'LinkedServiceReference'
    }
  }
  dependsOn: [
    dataFactoryName_azureStorageLinkedService
  ]
}

resource dataFactoryName_outputDataset 'Microsoft.DataFactory/factories/datasets@2018-06-01' = {
  parent: dataFactory
  name: '${outputDatasetName}'
  properties: {
    type: 'AzurePostgreSqlTable'
    typeProperties: {
      tableName: postgreSqlTableName
    }
    linkedServiceName: {
      referenceName: azurePostgreSqlDatabaseLinkedServiceName
      type: 'LinkedServiceReference'
    }
  }
  dependsOn: [
    dataFactoryName_azurePostgreSqlDatabaseLinkedService
  ]
}

resource dataFactoryName_pipeline 'Microsoft.DataFactory/factories/pipelines@2018-06-01' = {
  parent: dataFactory
  name: '${pipelineName}'
  properties: {
    activities: [
      {
        type: 'Copy'
        typeProperties: {
          source: {
            type: 'BlobSource'
            recursive: true
          }
          sink: {
            type: 'AzurePostgreSqlSink'
            writeBatchSize: 10000
          }
        }
        name: 'MyCopyActivity'
        inputs: [
          {
            referenceName: inputDatasetName
            type: 'DatasetReference'
          }
        ]
        outputs: [
          {
            referenceName: outputDatasetName
            type: 'DatasetReference'
          }
        ]
      }
    ]
  }
  dependsOn: [
    dataFactoryName_inputDataset
    dataFactoryName_outputDataset
  ]
}
