@description('Name of Airflow web app')
param siteName string = concat('airflow-', uniqueString(resourceGroup().id))

@description('Tier for Service Plan')
@allowed([
  'Standard'
  'Premium'
  'PremiumV2'
])
param servicePlanTier string = 'PremiumV2'

@description('Size for Service Plan')
@allowed([
  'S1'
  'S2'
  'S3'
  'P1'
  'P2'
  'P3'
  'P1V2'
  'P2V2'
  'P3V3'
])
param servicePlanSku string = 'P1V2'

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
  'B_Gen5_1'
  'B_Gen5_2'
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
  'Basic'
  'GeneralPurpose'
  'MemoryOptimized'
])
param databaseSkuTier string = 'GeneralPurpose'

@description('PostgreSQL version')
@allowed([
  '9.5'
  '9.6'
])
param postgresqlVersion string = '9.6'

@description('Azure database for PostgreSQL sku family')
param databaseSkuFamily string = 'Gen5'

@description('Location for all the resources.')
param location string = resourceGroup().location

var databaseName = 'airflowdb'
var serverName = '${siteName}pgserver'
var AirflowUserName = '${administratorLogin}@${serverName}'
var hostingPlanName = '${siteName}serviceplan'

resource appSite 'Microsoft.Web/sites@2020-06-01' = {
  name: siteName
  location: location
  properties: {
    siteConfig: {
      linuxFxVersion: 'DOCKER|puckel/docker-airflow:latest'
    }
    name: siteName
    serverFarmId: hostingPlan.id
  }
  dependsOn: [
    serverName_database
  ]
}

resource siteName_appsettings 'Microsoft.Web/sites/config@2020-06-01' = {
  parent: appSite
  name: 'appsettings'
  tags: {
    displayName: 'AirflowappSettings'
  }
  properties: {
    AIRFLOW__CORE__SQL_ALCHEMY_CONN: 'postgresql://${AirflowUserName}:${administratorLoginPassword}@${reference(resourceId('Microsoft.DBforPostgreSQL/servers', serverName)).fullyQualifiedDomainName}:5432/${databaseName}'
    AIRFLOW__CORE__LOAD_EXAMPLES: 'true'
    WEBSITES_ENABLE_APP_SERVICE_STORAGE: 'true'
  }
}

resource hostingPlan 'Microsoft.Web/serverfarms@2020-06-01' = {
  name: hostingPlanName
  location: location
  properties: {
    name: hostingPlanName
    workerSizeId: '1'
    reserved: true
    numberOfWorkers: '1'
  }
  sku: {
    Tier: servicePlanTier
    Name: servicePlanSku
  }
  kind: 'linux'
}

resource dbServer 'Microsoft.DBforPostgreSQL/servers@2017-12-01' = {
  location: location
  name: serverName
  sku: {
    name: databaseSkuName
    tier: databaseSkuTier
    capacity: databaseSkuCapacity
    size: databaseSkuSizeMB
    family: databaseSkuFamily
  }
  properties: {
    createMode: 'Default'
    version: postgresqlVersion
    administratorLogin: administratorLogin
    administratorLoginPassword: administratorLoginPassword
    storageMB: databaseSkuSizeMB
  }
}

resource serverName_serverName_firewall 'Microsoft.DBforPostgreSQL/servers/firewallrules@2017-12-01' = {
  parent: dbServer
  location: location
  name: '${serverName}firewall'
  properties: {
    startIpAddress: '0.0.0.0'
    endIpAddress: '255.255.255.255'
  }
}

resource serverName_database 'Microsoft.DBforPostgreSQL/servers/databases@2017-12-01' = {
  parent: dbServer
  name: '${databaseName}'
  properties: {
    charset: 'utf8'
    collation: 'English_United States.1252'
  }
}
