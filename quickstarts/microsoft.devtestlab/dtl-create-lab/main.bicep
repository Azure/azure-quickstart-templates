@description('The name of the new lab instance to be created')
param newLabName string

@description('Location for all resources.')
param location string = resourceGroup().location

resource newLab 'Microsoft.DevTestLab/labs@2018-10-15-preview' = {
  name: newLabName
  location: location
}

output labId string = newLab.id
