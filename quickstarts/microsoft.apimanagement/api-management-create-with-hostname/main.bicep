@description('The email address of the owner of the service')
@minLength(1)
param publisherEmail string

@description('The name of the owner of the service')
@minLength(1)
param publisherName string

@description('The pricing tier of this API Management service')
@allowed([
  'Developer'
  'Standard'
  'Premium'
])
param sku string = 'Premium'

@description('The instance size of this API Management service.')
param skuCount int = 1

@description('Proxy Custom hostname 1.')
param proxyCustomHostname1 string

@description('Base-64 encoded SSL .pfx Certificate for proxy custom hostname.')
@secure()
param proxyCustomHostnameBase64EncodedPfxCertificate1 string

@description('Proxy SSL certificate password.')
@secure()
param proxySSLCertificatePassword1 string

@description('Proxy Custom hostname.')
param proxyCustomHostname2 string

@description('Base-64 encoded SSL .pfx Certificate for proxy custom hostname.')
@secure()
param proxyCustomHostnameBase64EncodedPfxCertificate2 string

@description('Proxy SSL certificate password.')
@secure()
param proxySSLCertificatePassword2 string

@description('Portal Custom hostname.')
param portalCustomHostname string

@description('Base-64 encoded SSL .pfx Certificate for portal custom hostname.')
@secure()
param portalCustomHostnameBase64EncodedPfxCertificate string

@description('Portal SSL certificate password.')
@secure()
param portalSSLCertificatePassword string

@description('Location for all resources.')
param location string = resourceGroup().location

var apiManagementServiceName = concat('apiservice', uniqueString(resourceGroup().id))

resource apiManagementService 'Microsoft.ApiManagement/service@2021-08-01' = {
  name: apiManagementServiceName
  location: location
  tags: {}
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
        hostName: proxyCustomHostname1
        encodedCertificate: proxyCustomHostnameBase64EncodedPfxCertificate1
        certificatePassword: proxySSLCertificatePassword1
        negotiateClientCertificate: false
      }
      {
        type: 'Proxy'
        hostName: proxyCustomHostname2
        encodedCertificate: proxyCustomHostnameBase64EncodedPfxCertificate2
        certificatePassword: proxySSLCertificatePassword2
        negotiateClientCertificate: false
      }
      {
        type: 'DeveloperPortal'
        hostName: portalCustomHostname
        encodedCertificate: portalCustomHostnameBase64EncodedPfxCertificate
        certificatePassword: portalSSLCertificatePassword
        negotiateClientCertificate: false
      }
    ]
  }
}
