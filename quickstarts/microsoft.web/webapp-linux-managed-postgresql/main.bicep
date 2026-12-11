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

@description('Azure database for PostgreSQL vCores capacity')
@allowed([
  2
  4
  8
  16
  32
])
param databaseSkucapacity int = 2

@description('Azure database for PostgreSQL sku name : ')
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
])
param postgresqlVersion string = '9.6'

@description('Location for all resources.')
param location string = resourceGroup().location

var databaseName = '${siteName}database'
var serverName = '${siteName}pgserver'
var hostingPlanName = '${siteName}serviceplan'

resource site 'Microsoft.Web/sites@2019-08-01' = {
  name: siteName
  properties: {
    siteConfig: {
      linuxFxVersion: 'node|6.10'
      connectionStrings: [
        {
          name: 'defaultConnection'
          ConnectionString: 'Database=${databaseName};Server=${reference(resourceId('Microsoft.DBforPostgreSQL/servers', serverName)).fullyQualifiedDomainName};User Id=${administratorLogin}@${serverName};Password=${administratorLoginPassword}'
          type: 'PostgreSQL'
        }
      ]
    }
    name: siteName
    serverFarmId: hostingPlan.id
  }
  location: location
}

resource hostingPlan 'Microsoft.Web/serverfarms@2019-08-01' = {
  name: hostingPlanName
  location: location
  properties: {
    name: hostingPlanName
    workerSizeId: '1'
    reserved: true
    numberOfWorkers: '1'
  }
  sku: {
    Tier: 'Standard'
    Name: 'S1'
  }
  kind: 'linux'
}

resource server 'Microsoft.DBforPostgreSQL/servers@2017-12-01' = {
  location: location
  name: serverName
  properties: {
    createMode: 'Default'
    version: postgresqlVersion
    administratorLogin: administratorLogin
    administratorLoginPassword: administratorLoginPassword
    storageMB: databaseSkuSizeMB
  }
  sku: {
    name: databaseSkuName
    tier: databaseSkuTier
    capacity: databaseSkucapacity
    size: databaseSkuSizeMB
    family: 'Gen5'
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
