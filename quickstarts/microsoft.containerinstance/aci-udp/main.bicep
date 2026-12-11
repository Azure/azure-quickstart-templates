@description('Name for the container group')
param containerName string

@description('Container image to deploy. Should be of the form accountName/imagename:tag for images stored in Docker Hub or a fully qualified URI for a private registry like the Azure Container Registry.')
param containerURI string = 'annonator/aciudptest:latest'

@description('The host OS needed for your container')
@allowed([
  'Linux'
  'Windows'
])
param osType string = 'Linux'

@description('The number of CPU cores to allocate to the container. Must be an integer.')
param numberCores string = '1'

@description('The amount of memory to allocate to the container in gigabytes.')
param memory string = '1.5'

@description('The Ports that should be exposed.')
param ports string = '1234'

@description('The Protocol used to expose the Port.')
param portProtocol string = 'udp'

@description('Location for all resources.')
param location string = resourceGroup().location

var containernameVar = containerName
var containeruriVar = containerURI
var ostypeVar = osType
var numbercoresVar = int(numberCores)
var memoryVar = json(memory)
var port = ports
var randomName = '-${substring(containerName,0,3)}'

resource containerGroups 'Microsoft.ContainerInstance/containerGroups@2020-11-01' = {
  name: '${containernameVar}${randomName}1'
  location: location
  properties: {
    containers: [
      {
        name: containernameVar
        properties: {
          image: containeruriVar
          ports: [
            {
              protocol: portProtocol
              port: port
            }
          ]
          resources: {
            requests: {
              cpu: numbercoresVar
              memoryInGb: memoryVar
            }
          }
        }
      }
    ]
    osType: ostypeVar
    ipAddress: {
      type: 'Public'
      ports: [
        {
          protocol: portProtocol
          port: port
        }
      ]
    }
  }
}
