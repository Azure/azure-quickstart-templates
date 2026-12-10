@description('The email address of the owner of the service.')
@minLength(1)
param publisherEmail string

@description('The name of the owner of the service.')
@minLength(1)
param publisherName string

@description('The pricing tier of this API Management service.')
@allowed([
  'Developer'
  'Basic'
  'Standard'
  'Premium'
])
param sku string = 'Developer'

@description('The instance size of this API Management service.')
param skuCount int = 1

@description('Proxy Custom hostname.')
param proxyCustomHostname string

@description('The base 64 encoded certificate issued to domain of the proxy custom hostname.')
param proxyCustomHostnameBase64EncodedPfxCertificate string

@description('Certificate Password.')
@secure()
param proxySSLCertificatePassword string = ''

@description('Location for all resources.')
param location string = resourceGroup().location

var apiManagementServiceName = concat('apiservice1', uniqueString(resourceGroup().id))

resource apiManagementService 'Microsoft.ApiManagement/service@2020-12-01' = {
  name: apiManagementServiceName
  location: location
  sku: {
    name: sku
    capacity: skuCount
  }
  properties: {
    publisherEmail: publisherEmail
    publisherName: publisherName
    hostnameConfigurations: [
      {
        type: 'Proxy'
        hostName: concat(proxyCustomHostname)
        encodedCertificate: proxyCustomHostnameBase64EncodedPfxCertificate
        certificatePassword: proxySSLCertificatePassword
        negotiateClientCertificate: false
      }
    ]
  }
}
