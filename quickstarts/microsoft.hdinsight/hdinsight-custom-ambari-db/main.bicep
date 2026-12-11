@description('The name of the HDInsight cluster to create. This must be unique, less than 59 characters, can contain letters, numbers, and hyphens (the first and last characters must be a letter or number).  The name cannot contain a reserved keyword.')
@maxLength(59)
param clusterName string = concat('hdi-', uniqueString(resourceGroup().id))

@description('The HDInsight version to deploy.')
param clusterVersion string = '4.0'

@description('These credentials can be used to submit jobs to the cluster and to log into cluster dashboards. The cluster login username must be 2-20 characters and consist of digits, lowercase letters, and/or the following special characters: (!#$%&\'()-^_`{}~).  The name cannot contain a reserved keyword.')
@minLength(2)
@maxLength(20)
param clusterLoginUserName string

@description('The password must be at least 10 characters in length and must contain at least one digit, one upper case letter, one lower case letter, and one non-alphanumeric character.  The following characters are not allowed (single-quote, double-quote, backslash, right-bracket, full-stop). Also, the password must not contain 3 consecutive characters from the cluster username or SSH username.')
@minLength(10)
@secure()
param clusterLoginPassword string

@description('These credentials can be used to remotely access the cluster. The SSH username can only consist of digits, upper or lowercase letters, and/or the following special characters (%&\'^_`{}~). Also, it cannot be the same as the cluster login username or a reserved word.')
@minLength(2)
param sshUserName string

@description('SSH password must be 6-72 characters long and must contain at least one digit, one upper case letter, and one lower case letter.  It must not contain any 3 consecutive characters from the SSH username.')
@minLength(6)
@maxLength(72)
@secure()
param sshPassword string

@description('This is the headnode Azure Virtual Machine size, and will affect the cost. If you don\'t know, just leave the default value.')
@allowed([
  'Standard_A4_v2'
  'Standard_A8_v2'
  'Standard_E2_v3'
  'Standard_E4_v3'
  'Standard_E8_v3'
  'Standard_E16_v3'
  'Standard_E20_v3'
  'Standard_E32_v3'
  'Standard_E48_v3'
])
param HeadNodeVirtualMachineSize string = 'Standard_E4_v3'

@description('This is the worerdnode Azure Virtual Machine size, and will affect the cost. If you don\'t know, just leave the default value.')
@allowed([
  'Standard_A4_v2'
  'Standard_A8_v2'
  'Standard_E2_v3'
  'Standard_E4_v3'
  'Standard_E8_v3'
  'Standard_E16_v3'
  'Standard_E20_v3'
  'Standard_E32_v3'
  'Standard_E48_v3'
])
param WorkerNodeVirtualMachineSize string = 'Standard_E8_v3'

@description('The number of worker nodes in the cluster.')
param workerNodeCount int = 4

@description('The resource group name of the storage account to use as the cluster\'s default storage.')
param existingClusterStorageResourceGroup string = resourceGroup().name

@description('The name of the storage account to use as the cluster\'s default storage.')
param existingClusterStorageAccountName string

@description('The name of the storage container to use.')
param newOrExistingClusterStorageContainerName string

@description('The name of the resource group where the existing SQL server is to use for the new external metastore SQL db.')
param existingSQLServerResourceGroup string = resourceGroup().name

@description('The name of the existing SQL server to use for the new external metastore SQL db.')
param existingSQLServerName string

@description('The external Hive metastore\'s existing SQL server admin username.')
param existingSQLServerUsername string

@description('The external Hive metastore\'s existing SQL server admin password.')
@secure()
param existingSQLServerPassword string

@description('The name of the new SQL db to create to serve as the external metastores.')
param newMetastoreDBName string = concat('metastoredb', uniqueString(resourceGroup().id))

@description('The existing virtual network resource group name.')
param existingVirtualNetworkResourceGroup string = resourceGroup().name

@description('The existing virtual network name.')
param existingVirtualNetworkName string

@description('The existing virtual network subnet name.')
param existingVirtualNetworkSubnetName string

@description('Location for all resources.')
param location string = resourceGroup().location

var sqldbname = '${existingSQLServerName}/${newMetastoreDBName}'

module sqlDbDeployment './nested_sqlDbDeployment.bicep' = {
  name: 'sqlDbDeployment'
  scope: resourceGroup(existingSQLServerResourceGroup)
  params: {
    variables_sqldbname: sqldbname
    location: location
  }
}

resource cluster 'Microsoft.HDInsight/clusters@2018-06-01-preview' = {
  name: clusterName
  location: location
  properties: {
    clusterVersion: clusterVersion
    osType: 'Linux'
    clusterDefinition: {
      kind: 'hadoop'
      configurations: {
        gateway: {
          'restAuthCredential.isEnabled': true
          'restAuthCredential.username': clusterLoginUserName
          'restAuthCredential.password': clusterLoginPassword
        }
        'hive-site': {
          'javax.jdo.option.ConnectionDriverName': 'com.microsoft.sqlserver.jdbc.SQLServerDriver'
          'javax.jdo.option.ConnectionURL': 'jdbc:sqlserver://${reference(resourceId(existingSQLServerResourceGroup,'Microsoft.Sql/servers',existingSQLServerName),'2020-02-02-preview').fullyQualifiedDomainName};database=${newMetastoreDBName};encrypt=true;trustServerCertificate=true;create=false;loginTimeout=300'
          'javax.jdo.option.ConnectionUserName': existingSQLServerUsername
          'javax.jdo.option.ConnectionPassword': existingSQLServerPassword
        }
        'hive-env': {
          hive_database: 'Existing MSSQL Server database with SQL authentication'
          hive_database_name: newMetastoreDBName
          hive_database_type: 'mssql'
          hive_existing_mssql_server_database: newMetastoreDBName
          hive_existing_mssql_server_host: reference(
            resourceId(existingSQLServerResourceGroup, 'Microsoft.Sql/servers', existingSQLServerName),
            '2020-02-02-preview'
          ).fullyQualifiedDomainName
          hive_hostname: reference(
            resourceId(existingSQLServerResourceGroup, 'Microsoft.Sql/servers', existingSQLServerName),
            '2020-02-02-preview'
          ).fullyQualifiedDomainName
        }
        'ambari-conf': {
          'database-server': reference(
            resourceId(existingSQLServerResourceGroup, 'Microsoft.Sql/servers', existingSQLServerName),
            '2020-02-02-preview'
          ).fullyQualifiedDomainName
          'database-name': newMetastoreDBName
          'database-user-name': existingSQLServerUsername
          'database-user-password': existingSQLServerPassword
        }
      }
    }
    storageProfile: {
      storageaccounts: [
        {
          name: replace(
            replace(
              reference(
                resourceId(
                  existingClusterStorageResourceGroup,
                  'Microsoft.Storage/storageAccounts/',
                  existingClusterStorageAccountName
                ),
                '2021-04-01'
              ).primaryEndpoints.blob,
              'https:',
              ''
            ),
            '/',
            ''
          )
          isDefault: true
          container: newOrExistingClusterStorageContainerName
          key: listKeys(
            resourceId(
              existingClusterStorageResourceGroup,
              'Microsoft.Storage/storageAccounts',
              existingClusterStorageAccountName
            ),
            '2021-04-01'
          ).keys[0].value
        }
      ]
    }
    computeProfile: {
      roles: [
        {
          name: 'headnode'
          targetInstanceCount: 2
          hardwareProfile: {
            vmSize: HeadNodeVirtualMachineSize
          }
          osProfile: {
            linuxOperatingSystemProfile: {
              username: sshUserName
              password: sshPassword
            }
          }
          virtualNetworkProfile: {
            id: resourceId(
              existingVirtualNetworkResourceGroup,
              'Microsoft.Network/virtualNetworks',
              existingVirtualNetworkName
            )
            subnet: resourceId(
              existingVirtualNetworkResourceGroup,
              'Microsoft.Network/virtualNetworks/subnets',
              existingVirtualNetworkName,
              existingVirtualNetworkSubnetName
            )
          }
        }
        {
          name: 'workernode'
          targetInstanceCount: workerNodeCount
          hardwareProfile: {
            vmSize: WorkerNodeVirtualMachineSize
          }
          osProfile: {
            linuxOperatingSystemProfile: {
              username: sshUserName
              password: sshPassword
            }
          }
          virtualNetworkProfile: {
            id: resourceId(
              existingVirtualNetworkResourceGroup,
              'Microsoft.Network/virtualNetworks',
              existingVirtualNetworkName
            )
            subnet: resourceId(
              existingVirtualNetworkResourceGroup,
              'Microsoft.Network/virtualNetworks/subnets',
              existingVirtualNetworkName,
              existingVirtualNetworkSubnetName
            )
          }
        }
      ]
    }
  }
  dependsOn: [
    sqlDbDeployment
  ]
}

output cluster object = cluster.properties
