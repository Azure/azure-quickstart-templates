@description('batch acount name')
param batchservice string

@description('certificate securestring reference to keyvault')
@secure()
param certdata string

@description('keyvault certificate thumbprint')
@secure()
param certthumbprint string

@description('keyvault certificate pfx password')
@secure()
param certpassword string

var certName = '${batchservice}/SHA1-${certthumbprint}'

resource batchAccountCertificate 'Microsoft.Batch/batchAccounts/certificates@2021-01-01' = {
  name: certName
  properties: {
    format: 'Pfx'
    thumbprint: certthumbprint
    thumbprintAlgorithm: 'SHA1'
    data: certdata
    password: certpassword
  }
}
