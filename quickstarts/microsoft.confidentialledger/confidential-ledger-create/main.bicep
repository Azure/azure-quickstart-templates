@description('Ledger Name')
@minLength(3)
@maxLength(24)
param ledgerName string

@description('Oid of the user')
param principalId string

@description('Location for all resources.')
param location string = resourceGroup().location

resource ledger 'Microsoft.ConfidentialLedger/ledgers@2020-12-01-preview' = {
  name: ledgerName
  location: location
  properties: {
    ledgerType: 'Public'
    aadBasedSecurityPrincipals: [
      {
        principalId: principalId
        ledgerRoleName: 'Administrator'
      }
    ]
  }
}
