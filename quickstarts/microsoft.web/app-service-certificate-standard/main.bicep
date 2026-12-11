@description('Name of the App Service Certificate')
param certificateOrderName string

@description('App Service Certificate type')
@allowed([
  'StandardDomainValidatedSsl'
  'StandardDomainValidatedWildCardSsl'
])
param productType string = 'StandardDomainValidatedSsl'

@description('Existing Key Vault resource Id that already has access policies to allow Microsoft.CertificateRegistration and Microsoft.Web RPs to perform required operations on secret (Checkout README.md for more information)')
param existingKeyVaultId string

@description('Existing App name to use for verification and assignment. This App should have the domain assigned as a custom domain')
param existingAppName string

@description('Hostname for App Service Certificate. The root and www subdomain should be assigned to the Web App as custom domains')
param rootHostname string

@description('App location')
param existingAppLocation string

@description('Location for all resources.')
param location string = resourceGroup().location

var distinguishedName = concat('CN=', rootHostname)
var wwwHostname = concat('www.', rootHostname)

resource certificateOrder 'Microsoft.CertificateRegistration/certificateOrders@2015-08-01' = {
  name: certificateOrderName
  location: 'global'
  properties: {
    DistinguishedName: distinguishedName
    ValidityInYears: 1
    ProductType: productType
  }
}

resource domainOwnershipIdentifier 'Microsoft.Web/sites/domainOwnershipIdentifiers@2016-08-01' = {
  name: concat(existingAppName, concat('/', certificateOrderName))
  location: existingAppLocation
  properties: {
    id: reference(resourceId('Microsoft.CertificateRegistration/certificateOrders', certificateOrderName)).DomainVerificationToken
  }
  dependsOn: [
    certificateOrder
  ]
}

resource orderCertificate 'Microsoft.CertificateRegistration/certificateOrders/certificates@2015-08-01' = {
  name: concat(certificateOrderName, concat('/', certificateOrderName))
  location: 'global'
  properties: {
    keyVaultId: existingKeyVaultId
    keyVaultSecretName: certificateOrderName
  }
  dependsOn: [
    certificateOrder
    domainOwnershipIdentifier
  ]
}

resource webCertificate 'Microsoft.Web/certificates@2015-08-01' = {
  name: certificateOrderName
  location: existingAppLocation
  properties: {
    keyVaultId: existingKeyVaultId
    keyVaultSecretName: certificateOrderName
  }
  dependsOn: [
    orderCertificate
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
    webCertificate
  ]
}
