@description('The name of the Data Lake Analytics account to create.')
param adlAnalyticsName string

@description('The name of the Data Lake Store account to create.')
param adlStoreName string

@description('The location in which the resources will be created.')
param location string = resourceGroup().location

resource adlStore 'Microsoft.DataLakeStore/accounts@2016-11-01' = {
  name: adlStoreName
  location: location
  properties: {}
}

resource adlAnalytics 'Microsoft.DataLakeAnalytics/accounts@2016-11-01' = {
  name: adlAnalyticsName
  location: location
  properties: {
    defaultDataLakeStoreAccount: adlStoreName
    dataLakeStoreAccounts: [
      {
        name: adlStoreName
      }
    ]
  }
  dependsOn: [
    adlStore
  ]
}

output adlAnalyticsAccount object = adlAnalytics.properties
output adlStoreAccount object = adlStore.properties
