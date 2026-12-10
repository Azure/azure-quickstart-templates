@description('The name of the Managed Cluster resource.')
param clusterName string

@description('The location of the Managed Cluster resource.')
param location string = resourceGroup().location

@description('Disk size (in GB) to provision for each of the agent pool nodes. This value minimun 30 to 1023. Specifying 100 is the default value required to be attached to Azure ML.')
@minValue(30)
@maxValue(1023)
param osDiskSizeGB int = 100

@description('The number of nodes for the cluster.')
@minValue(1)
@maxValue(50)
param agentCount int = 3

@description('A CIDR notation IP range from which to assign pod IPs when kubenet is used')
param podCidr string = '10.244.0.0/16'

@description('A CIDR notation IP range from which to assign service cluster IPs.')
param serviceCidr string = '10.0.0.0/16'

@description('An IP address assigned to the Kubernetes DNS service')
param dnsServiceIP string = '10.0.0.10'

@description('A specific IP address and netmask for the Docker bridge, using standard CIDR notation.')
param dockerBridgeCidr string = '172.17.0.1/16'

@description('The size of the VM instances')
param agentVMSize string = 'Standard_D4_v3'

@description('Supported Azure Kubernetes version')
param kubernetesVersion string

@description('User name for the Linux Virtual Machines.')
param linuxAdminUsername string

@description('Configure all linux machines with the SSH RSA public key string. Your key should include three parts, for example \'ssh-rsa AAAAB...snip...UcyupgH azureuser@linuxvm\'')
param sshRSAPublicKey string

var dnsPrefix = clusterName

resource cluster 'Microsoft.ContainerService/managedClusters@2020-03-01' = {
  name: clusterName
  location: location
  sku: {
    name: 'Basic'
    tier: 'Free'
  }
  identity: {
    type: 'SystemAssigned'
  }
  properties: {
    kubernetesVersion: kubernetesVersion
    dnsPrefix: dnsPrefix
    agentPoolProfiles: [
      {
        name: 'agentpool'
        count: 3
        vmSize: agentVMSize
        osDiskSizeGB: osDiskSizeGB
        maxPods: 110
        type: 'VirtualMachineScaleSets'
        orchestratorVersion: kubernetesVersion
        mode: 'System'
        osType: 'Linux'
      }
    ]
    linuxProfile: {
      adminUsername: linuxAdminUsername
      ssh: {
        publicKeys: [
          {
            keyData: sshRSAPublicKey
          }
        ]
      }
    }
    servicePrincipalProfile: {
      clientId: 'msi'
    }
    nodeResourceGroup: 'MC_${resourceGroup().name}_${clusterName}_${location}'
    enableRBAC: true
    networkProfile: {
      networkPlugin: 'kubenet'
      loadBalancerSku: 'Basic'
      podCidr: podCidr
      serviceCidr: serviceCidr
      dnsServiceIP: dnsServiceIP
      dockerBridgeCidr: dockerBridgeCidr
      outboundType: 'loadBalancer'
    }
  }
}

resource agentPool 'Microsoft.ContainerService/managedClusters/agentPools@2020-03-01' = {
  parent: cluster
  name: 'agentpool'
  properties: {
    count: agentCount
    vmSize: agentVMSize
    osDiskSizeGB: osDiskSizeGB
    maxPods: 110
    type: 'VirtualMachineScaleSets'
    orchestratorVersion: kubernetesVersion
    mode: 'System'
    osType: 'Linux'
  }
}
