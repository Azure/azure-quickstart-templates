@description('The name of the HDInsight cluster to create. This must be unique, less than 59 characters, can contain letters, numbers, and hyphens (the first and last characters must be a letter or number).  The name cannot contain a reserved keyword.')
@maxLength(59)
param ClusterName string = concat('hdi-', uniqueString(resourceGroup().id))

@description('The type of the HDInsight cluster to create.')
@allowed([
  'hadoop'
  'intractivehive'
  'hbase'
  'storm'
  'spark'
])
param ClusterType string = 'hadoop'

@description('The HDInsight cluster version to create.')
@allowed([
  '3.6'
  '4.0'
])
param ClusterVersion string = '4.0'

@description('These credentials can be used to submit jobs to the cluster and to log into cluster dashboards. The cluster login username must be 2-20 characters and consist of digits, lowercase letters, and/or the following special characters: (!#$%&\'()-^_`{}~).  The name cannot contain a reserved keyword.')
@minLength(2)
@maxLength(20)
param ClusterLoginUserName string = 'admin'

@description('The password must be at least 10 characters in length and must contain at least one digit, one upper case letter, one lower case letter, and one non-alphanumeric character.  The following characters are not allowed (single-quote, double-quote, backslash, right-bracket, full-stop). Also, the password must not contain 3 consecutive characters from the cluster username or SSH username.')
@minLength(10)
@secure()
param ClusterLoginPassword string

@description('These credentials can be used to remotely access the cluster. The SSH username can only consist of digits, upper or lowercase letters, and/or the following special characters (%&\'^_`{}~). Also, it cannot be the same as the cluster login username or a reserved word.')
@minLength(2)
param sshUserName string

@description('SSH password must be 6-72 characters long and must contain at least one digit, one upper case letter, and one lower case letter.  It must not contain any 3 consecutive characters from the cluster login name')
@minLength(6)
@maxLength(72)
@secure()
param sshPassword string

@description('The existing storage resource group name.')
param clusterStorageResourceGroup string = resourceGroup().name

@description('The short name of the default Azure storage account name. This account needs to be secure transfer enabled.')
param storageAccountName string

@description('Location for all resources.')
param Location string = resourceGroup().location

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

@description('This is the workdernode Azure Virtual Machine size, and will affect the cost. If you don\'t know, just leave the default value.')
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
param WorkerNodeVirtualMachineSize string = 'Standard_E4_v3'

resource cluster 'Microsoft.HDInsight/clusters@2018-06-01-preview' = {
  name: ClusterName
  location: Location
  properties: {
    clusterVersion: ClusterVersion
    osType: 'Linux'
    tier: 'Standard'
    clusterDefinition: {
      kind: ClusterType
      configurations: {
        gateway: {
          'restAuthCredential.isEnabled': true
          'restAuthCredential.username': ClusterLoginUserName
          'restAuthCredential.password': ClusterLoginPassword
        }
      }
    }
    storageProfile: {
      storageaccounts: [
        {
          name: replace(
            replace(
              reference(
                resourceId(clusterStorageResourceGroup, 'Microsoft.Storage/storageAccounts/', storageAccountName),
                '2021-04-01'
              ).primaryEndpoints.blob,
              'https:',
              ''
            ),
            '/',
            ''
          )
          isDefault: true
          container: ClusterName
          key: listKeys(
            resourceId(clusterStorageResourceGroup, 'Microsoft.Storage/storageAccounts', storageAccountName),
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
        }
        {
          name: 'workernode'
          targetInstanceCount: 2
          hardwareProfile: {
            vmSize: WorkerNodeVirtualMachineSize
          }
          osProfile: {
            linuxOperatingSystemProfile: {
              username: sshUserName
              password: sshPassword
            }
          }
        }
      ]
    }
  }
}

output cluster object = reference(resourceId('Microsoft.HDInsight/clusters', ClusterName))
