@description('The name of the SQL logical server.')
param server string = uniqueString('sql', resourceGroup().id)

@description('Location for all resources.')
param location string = resourceGroup().location

@description('The name of the Azure AD admin for the SQL server.')
param aad_admin_name string

@description('The Object ID of the Azure AD admin.')
param aad_admin_objectid string

@description('The Tenant ID of the Azure Active Directory')
param aad_admin_tenantid string = subscription().tenantId

@allowed([
  'User'
  'Group'
  'Application'
])
param aad_admin_type string = 'User'
param aad_only_auth bool = true

resource servers 'Microsoft.Sql/servers@2020-11-01-preview' = {
  name: server
  location: location
  properties: {
    administrators: {
      login: aad_admin_name
      sid: aad_admin_objectid
      tenantId: aad_admin_tenantid
      principalType: aad_admin_type
      azureADOnlyAuthentication: aad_only_auth
    }
  }
}
