@description('Specifies a name for creating the migrate project.')
@maxLength(13)
param migrateProjectName string

@description('Specifies the location for all resources.')
@allowed([
  'centralus'
  'eastasia'
  'northeurope'
  'westeurope'
  'westus2'
  'australiasoutheast'
  'uksouth'
  'ukwest'
  'canadacentral'
  'centralindia'
  'southindia'
  'japaneast'
  'japanwest'
  'brazilsouth'
  'koreasouth'
  'koreacentral'
  'francecentral'
  'switzerlandnorth'
  'australiaeast'
  'southeastasia'
  'centraluseuap'
  'eastus2euap'
  'canadaeast'
  'southcentralus'
  'usgovvirginia'
  'usgovarizona'
])
param location string

resource migrateProject 'Microsoft.Migrate/MigrateProjects@2020-05-01' = {
  name: migrateProjectName
  location: location
  tags: {
    'Migrate Project': migrateProjectName
  }
  properties: {}
}

resource solutions 'Microsoft.Migrate/MigrateProjects/Solutions@2020-05-01' = {
  parent: migrateProject
  name: 'Servers-Assessment-ServerAssessment'
  properties: {
    tool: 'ServerAssessment'
    purpose: 'Assessment'
    goal: 'Servers'
    status: 'Active'
  }
}

resource solutions2 'Microsoft.Migrate/MigrateProjects/Solutions@2020-05-01' = {
  parent: migrateProject
  name: 'Servers-Discovery-ServerDiscovery'
  properties: {
    tool: 'ServerDiscovery'
    purpose: 'Discovery'
    goal: 'Servers'
    status: 'Inactive'
  }
}

resource solutions3 'Microsoft.Migrate/MigrateProjects/Solutions@2020-05-01' = {
  parent: migrateProject
  name: 'Servers-Migration-ServerMigration'
  properties: {
    tool: 'ServerMigration'
    purpose: 'Migration'
    goal: 'Servers'
    status: 'Active'
  }
}
