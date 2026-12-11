@description('Name of azure web app')
param siteName string

@description('Tier for Service Plan')
@allowed([
  'Basic'
  'Standard'
])
param servicePlanTier string = 'Basic'

@description('Size for Service Plan')
@allowed([
  'B1'
  'B2'
  'B3'
  'S1'
  'S2'
  'S3'
])
param servicePlanSku string = 'S2'

@description('Database administrator login name')
@minLength(6)
@maxLength(15)
param administratorLogin string

@description('Database administrator password')
@minLength(8)
@secure()
param administratorLoginPassword string

@description('Azure database for MySQL compute capacity in vCores (2,4,8,16,32)')
@allowed([
  2
  4
  8
  16
  32
])
param databaseSkuCapacity int = 2

@description('Azure database for MySQL sku name ')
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
])
param databaseSkuName string = 'GP_Gen5_2'

@description('Azure database for MySQL Sku Size ')
@allowed([
  102400
  51200
])
param databaseSkuSizeMB int = 51200

@description('Azure database for MySQL pricing tier')
@allowed([
  'GeneralPurpose'
  'MemoryOptimized'
])
param databaseSkuTier string = 'GeneralPurpose'

@description('MySQL version')
@allowed([
  '5.6'
  '5.7'
])
param mysqlVersion string = '5.7'

@description('Location for all the resources')
param location string = resourceGroup().location

@description('Azure database for MySQL sku family')
param databaseSkuFamily string = 'Gen5'

var databaseName = '${siteName}database'
var serverName = '${siteName}mysqlserver'
var jdbcSonarUserName = '${administratorLogin}@${serverName}'
var hostingPlanName = '${siteName}serviceplan'
var firewallrule = '${serverName}firewall'

resource appSite 'Microsoft.Web/sites@2019-08-01' = {
  name: siteName
  location: location
  properties: {
    siteConfig: {
      linuxFxVersion: 'DOCKER|SONARQUBE'
    }
    name: siteName
    serverFarmId: hostingPlan.id
  }
  dependsOn: [
    serverName_database
  ]
}

resource siteName_appsettings 'Microsoft.Web/sites/config@2019-08-01' = {
  parent: appSite
  name: 'appsettings'
  tags: {
    displayName: 'SonarappSettings'
  }
  properties: {
    SONARQUBE_JDBC_URL: 'jdbc:mysql://${reference(resourceId('Microsoft.DBforMySQL/servers', serverName)).fullyQualifiedDomainName}:3306/${databaseName}?verifyServerCertificate=true&useSSL=true&requireSSL=false&useUnicode=true&characterEncoding=utf8'
    SONARQUBE_JDBC_USERNAME: jdbcSonarUserName
    SONARQUBE_JDBC_PASSWORD: administratorLoginPassword
  }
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
    Tier: servicePlanTier
    Name: servicePlanSku
  }
  kind: 'linux'
}

resource dbServer 'Microsoft.DBforMySQL/servers@2017-12-01' = {
  name: serverName
  location: location
  sku: {
    name: databaseSkuName
    tier: databaseSkuTier
    capacity: databaseSkuCapacity
    size: databaseSkuSizeMB
    family: databaseSkuFamily
  }
  properties: {
    version: mysqlVersion
    administratorLogin: administratorLogin
    administratorLoginPassword: administratorLoginPassword
    storageMB: databaseSkuSizeMB
  }
}

resource serverName_firewallrule 'Microsoft.DBforMySQL/servers/firewallrules@2017-12-01' = {
  parent: dbServer
  location: location
  name: '${firewallrule}'
  properties: {
    startIpAddress: '0.0.0.0'
    endIpAddress: '255.255.255.255'
  }
}

resource serverName_database 'Microsoft.DBforMySQL/servers/databases@2017-12-01' = {
  parent: dbServer
  name: '${databaseName}'
  properties: {
    charset: 'utf8'
    collation: 'utf8_general_ci'
  }
  dependsOn: [
    serverName_firewallrule
  ]
}
