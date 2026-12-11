@description('Name of azure web app')
param siteName string

@description('Database administrator login name')
@minLength(1)
param administratorLogin string

@description('Database administrator password')
@minLength(8)
@maxLength(128)
@secure()
param administratorLoginPassword string

@description('Azure database for PostgreSQL compute capacity in vCores (2,4,8,16,32)')
@allowed([
  2
  4
  8
  16
  32
])
param databaseSkuCapacity int = 2

@description('Azure database for PostgreSQL sku name ')
@allowed([
  'GP_Gen5_2'
  'GP_Gen5_4'
  'GP_Gen5_8'
  'GP_Gen5_16'
  'GP_Gen5_32'
  'MO_Gen5_2'
  'MO_Gen5_4'
  'MO_Gen5_8'
  'MO_Gen5_16'
  'MO_Gen5_32'
  'B_Gen5_1'
  'B_Gen5_2'
])
param databaseSkuName string = 'GP_Gen5_2'

@description('Azure database for PostgreSQL Sku Size ')
@allowed([
  102400
  51200
])
param databaseSkuSizeMB int = 51200

@description('Azure database for PostgreSQL pricing tier')
@allowed([
  'GeneralPurpose'
  'MemoryOptimized'
  'Basic'
])
param databaseSkuTier string = 'GeneralPurpose'

@description('PostgreSQL version')
@allowed([
  '9.5'
  '9.6'
  '10.10'
  '11.5'
])
param postgresqlVersion string = '9.6'

@description('Location for all resources.')
param location string = resourceGroup().location

@description('Azure database for PostgreSQL sku family')
param databaseskuFamily string = 'Gen5'

var databaseName = '${siteName}database'
var serverName = '${siteName}pgserver'
var hostingPlanName = '${siteName}serviceplan'

resource hostingPlan 'Microsoft.Web/serverfarms@2020-06-01' = {
  name: hostingPlanName
  location: location
  properties: {
    name: hostingPlanName
    workerSize: '1'
    numberOfWorkers: 0
  }
  sku: {
    Tier: 'Standard'
    Name: 'S1'
  }
}

resource site 'Microsoft.Web/sites@2018-11-01' = {
  name: siteName
  location: location
  properties: {
    name: siteName
    serverFarmId: hostingPlan.id
  }
}

resource connectionStrings 'Microsoft.Web/sites/config@2018-11-01' = {
  parent: site
  name: 'connectionstrings'
  properties: {
    defaultConnection: {
      value: 'Database=${databaseName};Server=${reference(resourceId('Microsoft.DBforPostgreSQL/servers', serverName)).fullyQualifiedDomainName};User Id=${administratorLogin}@${serverName};Password=${administratorLoginPassword}'
      type: 'PostgreSQL'
    }
  }
}

resource server 'Microsoft.DBforPostgreSQL/servers@2017-12-01' = {
  location: location
  name: serverName
  sku: {
    name: databaseSkuName
    tier: databaseSkuTier
    capacity: databaseSkuCapacity
    size: databaseSkuSizeMB
    family: databaseskuFamily
  }
  properties: {
    version: postgresqlVersion
    administratorLogin: administratorLogin
    administratorLoginPassword: administratorLoginPassword
    storageMB: databaseSkuSizeMB
  }
}

resource databaseFirewallRule 'Microsoft.DBforPostgreSQL/servers/firewallrules@2017-12-01' = {
  parent: server
  location: location
  name: '${serverName}firewall'
  properties: {
    startIpAddress: '0.0.0.0'
    endIpAddress: '255.255.255.255'
  }
}

resource database 'Microsoft.DBforPostgreSQL/servers/databases@2017-12-01' = {
  parent: server
  name: '${databaseName}'
  properties: {
    charset: 'utf8'
    collation: 'English_United States.1252'
  }
}
