@description('Describes plan\'s pricing tier and instance size. Check details at https://azure.microsoft.com/en-us/pricing/details/app-service/')
@allowed([
  'F1'
  'D1'
  'B1'
  'B2'
  'B3'
  'S1'
  'S2'
  'S3'
  'P1'
  'P2'
  'P3'
  'P4'
])
param skuName string = 'F1'

@description('Describes plan\'s instance count')
@minValue(1)
@maxValue(10)
param skuCapacity int = 1

@description('The admin user of the SQL Server')
param administratorLogin string

@description('The password of the admin user of the SQL Server')
@secure()
param administratorLoginPassword string

@description('The name of the new database to create.')
param databaseName string

@description('The database collation for governing the proper use of characters.')
param collation string = 'SQL_Latin1_General_CP1_CI_AS'

@description('The type of database to create.')
@allowed([
  'Basic'
  'Standard'
  'Premium'
])
param edition string = 'Basic'

@description('The maximum size, in bytes, for the database')
param maxSizeBytes string = '1073741824'

@description('Describes the performance level for Edition')
@allowed([
  'Basic'
  'S0'
  'S1'
  'S2'
  'P1'
  'P2'
  'P3'
])
param requestedServiceObjectiveName string = 'Basic'

@description('The pricing tier of the new Azure Redis Cache.')
@allowed([
  'Basic'
  'Standard'
])
param cacheSKUName string = 'Basic'

@description('The family for the sku.')
@allowed([
  'C'
])
param cacheSKUFamily string = 'C'

@description('The size of the new Azure Redis Cache instance. ')
@minValue(0)
@maxValue(6)
@allowed([
  0
  1
  2
  3
  4
  5
  6
])
param cacheSKUCapacity int = 0

@description('Location for all resources.')
param location string = resourceGroup().location

var hostingPlanName = 'hostingplan${uniqueString(resourceGroup().id)}'
var webSiteName = 'webSite${uniqueString(resourceGroup().id)}'
var sqlserverName = 'sqlserver${uniqueString(resourceGroup().id)}'
var cacheName = 'cache${uniqueString(resourceGroup().id)}'

resource sqlserver 'Microsoft.Sql/servers@2020-08-01-preview' = {
  name: sqlserverName
  location: location
  tags: {
    displayName: 'SqlServer'
  }
  properties: {
    administratorLogin: administratorLogin
    administratorLoginPassword: administratorLoginPassword
    version: '12.0'
  }
}

resource database 'Microsoft.Sql/servers/databases@2020-02-02-preview' = {
  parent: sqlserver
  name: '${databaseName}'
  location: location
  tags: {
    displayName: 'Database'
  }
  properties: {
    edition: edition
    collation: collation
    maxSizeBytes: maxSizeBytes
    requestedServiceObjectiveName: requestedServiceObjectiveName
  }
}

resource allowAzureIps 'Microsoft.Sql/servers/firewallrules@2014-04-01-preview' = {
  parent: sqlserver
  location: location
  name: 'AllowAllWindowsAzureIps'
  properties: {
    endIpAddress: '0.0.0.0'
    startIpAddress: '0.0.0.0'
  }
}

resource hostingPlan 'Microsoft.Web/serverfarms@2015-08-01' = {
  name: hostingPlanName
  location: location
  tags: {
    displayName: 'HostingPlan'
  }
  sku: {
    name: skuName
    capacity: skuCapacity
  }
  properties: {
    name: hostingPlanName
  }
}

resource webSite 'Microsoft.Web/sites@2015-08-01' = {
  name: webSiteName
  location: location
  tags: {
    'hidden-related:${resourceGroup().id}/providers/Microsoft.Web/serverfarms/${hostingPlanName}': 'empty'
    displayName: 'Website'
  }
  properties: {
    name: webSiteName
    serverFarmId: hostingPlan.id
  }
  dependsOn: [
    cache
  ]
}

resource connectionStrings 'Microsoft.Web/sites/config@2015-08-01' = {
  parent: webSite
  name: 'connectionstrings'
  properties: {
    TeamContext: {
      value: 'Data Source=tcp:${sqlserver.properties.fullyQualifiedDomainName},1433;Initial Catalog=${databaseName};User Id=${administratorLogin}@${sqlserverName};Password=${administratorLoginPassword};'
      type: 'SQLServer'
    }
  }
}

resource appSettings 'Microsoft.Web/sites/config@2015-08-01' = {
  parent: webSite
  name: 'appsettings'
  properties: {
    CacheConnection: '${cacheName}.redis.cache.windows.net,abortConnect=false,ssl=true,password=${listKeys(cache.id,'2020-12-01').primaryKey}'
  }
}

resource cache 'Microsoft.Cache/Redis@2015-08-01' = {
  name: cacheName
  location: location
  tags: {
    displayName: 'cache'
  }
  properties: {
    sku: {
      name: cacheSKUName
      family: cacheSKUFamily
      capacity: cacheSKUCapacity
    }
  }
}
