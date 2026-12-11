@description('Name of the App Service Certificate')
param certificateOrderName string

@description('App Service Certificate type')
@allowed([
  'StandardDomainValidatedSsl'
  'StandardDomainValidatedWildCardSsl'
])
param productType string = 'StandardDomainValidatedWildCardSsl'

@description('Existing Key Vault resource Id that already has access policies to allow Microsoft.CertificateRegistration and Microsoft.Web RPs to perform required operations on secret (Checkout README.md for more information)')
param existingKeyVaultId string

@description('Existing App name to use for creating SSL bindings. This App should have the domain assigned as a custom domain')
param existingAppName string

@description('Hostname for App Service Certificate. The root and www subdomain should be assigned to the Web App as custom domains')
param rootHostname string

@description('App location')
param existingAppLocation string

@description('Location for all resources.')
param location string = resourceGroup().location

var distinguishedName = 'CN=*.${rootHostname}'
var wwwHostname = 'www.${rootHostname}'

resource certificateOrder 'Microsoft.CertificateRegistration/certificateOrders@2015-08-01' = {
  name: certificateOrderName
  location: 'global'
  properties: {
    DistinguishedName: distinguishedName
    ValidityInYears: 1
    ProductType: productType
  }
}

resource rootHostname_certificateOrder 'Microsoft.DomainRegistration/domains/domainOwnershipIdentifiers@2015-04-01' = {
  name: '${rootHostname}/${certificateOrderName}'
  location: 'global'
  properties: {
    ownershipId: reference(resourceId('Microsoft.CertificateRegistration/certificateOrders', certificateOrderName)).DomainVerificationToken
  }
  dependsOn: [
    certificateOrder
  ]
}

resource certificateOrderName_certificateOrder 'Microsoft.CertificateRegistration/certificateOrders/certificates@2015-08-01' = {
  parent: certificateOrder
  name: '${certificateOrderName}'
  location: 'global'
  properties: {
    keyVaultId: existingKeyVaultId
    keyVaultSecretName: certificateOrderName
  }
  dependsOn: [
    rootHostname_certificateOrder
  ]
}

resource Microsoft_Web_certificates_certificateOrder 'Microsoft.Web/certificates@2015-08-01' = {
  name: certificateOrderName
  location: existingAppLocation
  properties: {
    keyVaultId: existingKeyVaultId
    keyVaultSecretName: certificateOrderName
  }
  dependsOn: [
    certificateOrderName_certificateOrder
  ]
}

resource existingApp 'Microsoft.Web/sites@2015-08-01' = {
  name: existingAppName
  location: existingAppLocation
  properties: {
    name: existingAppName
    hostNameSslStates: [
      {
        name: rootHostname
        sslState: 1
        thumbprint: reference(resourceId('Microsoft.CertificateRegistration/certificateOrders', certificateOrderName)).SignedCertificate.Thumbprint
        toUpdate: true
      }
      {
        name: wwwHostname
        sslState: 1
        thumbprint: reference(resourceId('Microsoft.CertificateRegistration/certificateOrders', certificateOrderName)).SignedCertificate.Thumbprint
        toUpdate: true
      }
    ]
  }
  dependsOn: [
    Microsoft_Web_certificates_certificateOrder
  ]
}
