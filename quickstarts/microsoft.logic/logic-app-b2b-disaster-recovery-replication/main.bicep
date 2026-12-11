param AS2_DR_LogicApp_Name string = 'as2-dr'
param Edifact_DR_LogicApp_Name string = 'edifact-dr'
param X12_DR_LogicApp_Name string = 'x12-dr'

@description('Location of the Logic App.')
param location string = resourceGroup().location
param Primary_IntegrationAccountResourceGroup string = resourceGroup().name

@description('Integration Account Name')
param Primary_IntegrationAccountName string

@description('Integration Account Name')
param Secondary_IntegrationAccountName string
param AS2_Primary_Connection_Name string = 'as2-primary'
param AS2_Primary_Connection_DisplayName string = 'as2-primary'
param AS2_Secondary_Connection_Name string = 'as2-secondary'
param AS2_Secondary_Connection_DisplayName string = 'as2-secondary'
param Edifact_Primary_Connection_Name string = 'edifact-primary'
param Edifact_Primary_Connection_DisplayName string = 'edifact-primary'
param Edifact_Secondary_Connection_Name string = 'edifact-secondary'
param Edifact_Secondary_Connection_DisplayName string = 'edifact-secondary'
param X12_Primary_Connection_Name string = 'x12-primary'
param X12_Primary_Connection_DisplayName string = 'x12-primary'
param X12_Secondary_Connection_Name string = 'x12-secondary'
param X12_Secondary_Connection_DisplayName string = 'x12-secondary'

var as2id = subscriptionResourceId('Microsoft.Web/locations/managedApis', location, 'as2')
var edifactid = subscriptionResourceId('Microsoft.Web/locations/managedApis', location, 'edifact')
var x12id = subscriptionResourceId('Microsoft.Web/locations/managedApis', location, 'x12')

resource AS2_DR_LogicApp 'Microsoft.Logic/workflows@2019-05-01' = {
  properties: {
    state: 'Enabled'
    definition: {
      '$schema': 'https://schema.management.azure.com/providers/Microsoft.Logic/schemas/2016-06-01/workflowdefinition.json#'
      actions: {
        Add_or_update_MIC_contents: {
          type: 'ApiConnection'
          inputs: {
            body: '@triggerBody()'
            host: {
              connection: {
                name: '@parameters(\'$connections\')[\'as2-secondary\'][\'connectionId\']'
              }
            }
            method: 'put'
            path: '/createOrUpdateMicValues'
          }
        }
      }
      parameters: {
        '$connections': {
          defaultValue: {}
          type: 'Object'
        }
      }
      triggers: {
        When_a_MIC_value_is_created: {
          recurrence: {
            frequency: 'Minute'
            interval: 1
          }
          type: 'ApiConnection'
          inputs: {
            host: {
              connection: {
                name: '@parameters(\'$connections\')[\'as2-primary\'][\'connectionId\']'
              }
            }
            method: 'get'
            path: '/triggers/onCreatedMicValues'
          }
        }
      }
      contentVersion: '1.0.0.0'
      outputs: {}
    }
    parameters: {
      '$connections': {
        value: {
          'as2-primary': {
            id: as2id
            connectionId: AS2_Primary_Connection.id
            connectionName: AS2_Primary_Connection_Name
          }
          'as2-secondary': {
            id: as2id
            connectionId: AS2_Secondary_Connection.id
            connectionName: AS2_Secondary_Connection_Name
          }
        }
      }
    }
  }
  name: AS2_DR_LogicApp_Name
  location: location
}

resource Edifact_DR_LogicApp 'Microsoft.Logic/workflows@2019-05-01' = {
  properties: {
    state: 'Enabled'
    definition: {
      '$schema': 'https://schema.management.azure.com/providers/Microsoft.Logic/schemas/2016-06-01/workflowdefinition.json#'
      actions: {
        Add_or_update_control_numbers: {
          type: 'ApiConnection'
          inputs: {
            body: '@triggerBody()'
            host: {
              connection: {
                name: '@parameters(\'$connections\')[\'edifact-secondary\'][\'connectionId\']'
              }
            }
            method: 'put'
            path: '/controlnumbers'
          }
        }
      }
      parameters: {
        '$connections': {
          defaultValue: {}
          type: 'Object'
        }
      }
      triggers: {
        When_a_control_number_is_modified: {
          recurrence: {
            frequency: 'Minute'
            interval: 1
          }
          type: 'ApiConnection'
          inputs: {
            host: {
              connection: {
                name: '@parameters(\'$connections\')[\'edifact-primary\'][\'connectionId\']'
              }
            }
            method: 'get'
            path: '/triggers/onmodifiedcontrolnumber'
          }
        }
      }
      contentVersion: '1.0.0.0'
      outputs: {}
    }
    parameters: {
      '$connections': {
        value: {
          'edifact-primary': {
            id: edifactid
            connectionId: Edifact_Primary_Connection.id
            connectionName: Edifact_Primary_Connection_Name
          }
          'edifact-secondary': {
            id: edifactid
            connectionId: Edifact_Secondary_Connection.id
            connectionName: Edifact_Secondary_Connection_Name
          }
        }
      }
    }
  }
  name: Edifact_DR_LogicApp_Name
  location: location
}

resource Primary_IntegrationAccount 'Microsoft.Logic/integrationAccounts@2016-06-01' = {
  name: Primary_IntegrationAccountName
  location: location
  properties: {}
  sku: {
    name: 'Standard'
  }
}

resource Secondary_IntegrationAccount 'Microsoft.Logic/integrationAccounts@2016-06-01' = {
  name: Secondary_IntegrationAccountName
  location: location
  properties: {}
  sku: {
    name: 'Standard'
  }
}

resource X12_DR_LogicApp 'Microsoft.Logic/workflows@2019-05-01' = {
  properties: {
    state: 'Enabled'
    definition: {
      '$schema': 'https://schema.management.azure.com/providers/Microsoft.Logic/schemas/2016-06-01/workflowdefinition.json#'
      actions: {
        Add_or_update_control_numbers: {
          type: 'ApiConnection'
          inputs: {
            body: '@triggerBody()'
            host: {
              connection: {
                name: '@parameters(\'$connections\')[\'x12-secondary\'][\'connectionId\']'
              }
            }
            method: 'put'
            path: '/controlNumbers'
          }
        }
      }
      parameters: {
        '$connections': {
          defaultValue: {}
          type: 'Object'
        }
      }
      triggers: {
        When_a_control_number_is_modified: {
          recurrence: {
            frequency: 'Minute'
            interval: 1
          }
          type: 'ApiConnection'
          inputs: {
            host: {
              connection: {
                name: '@parameters(\'$connections\')[\'x12-primary\'][\'connectionId\']'
              }
            }
            method: 'get'
            path: '/triggers/onModifiedControlNumber'
          }
        }
      }
      contentVersion: '1.0.0.0'
      outputs: {}
    }
    parameters: {
      '$connections': {
        value: {
          'x12-secondary': {
            id: x12id
            connectionId: X12_Secondary_Connection.id
            connectionName: X12_Secondary_Connection_Name
          }
          'x12-primary': {
            id: x12id
            connectionId: X12_Primary_Connection.id
            connectionName: X12_Primary_Connection_Name
          }
        }
      }
    }
  }
  name: X12_DR_LogicApp_Name
  location: location
}

resource AS2_Primary_Connection 'MICROSOFT.WEB/CONNECTIONS@2016-06-01' = {
  name: AS2_Primary_Connection_Name
  location: location
  properties: {
    api: {
      id: as2id
    }
    displayName: AS2_Primary_Connection_DisplayName
    parameterValues: {
      integrationAccountId: resourceId(
        Primary_IntegrationAccountResourceGroup,
        'Microsoft.Logic/integrationaccounts',
        Primary_IntegrationAccountName
      )
      integrationAccountUrl: listCallbackURL(
        resourceId(
          Primary_IntegrationAccountResourceGroup,
          'Microsoft.Logic/integrationaccounts',
          Primary_IntegrationAccountName
        ),
        '2019-05-01'
      ).value
    }
  }
  dependsOn: [
    Primary_IntegrationAccount
  ]
}

resource AS2_Secondary_Connection 'MICROSOFT.WEB/CONNECTIONS@2016-06-01' = {
  name: AS2_Secondary_Connection_Name
  location: location
  properties: {
    api: {
      id: as2id
    }
    displayName: AS2_Secondary_Connection_DisplayName
    parameterValues: {
      integrationAccountId: Secondary_IntegrationAccount.id
      integrationAccountUrl: listCallbackURL(Secondary_IntegrationAccount.id, '2019-05-01').value
    }
  }
}

resource Edifact_Primary_Connection 'MICROSOFT.WEB/CONNECTIONS@2016-06-01' = {
  name: Edifact_Primary_Connection_Name
  location: location
  properties: {
    api: {
      id: edifactid
    }
    displayName: Edifact_Primary_Connection_DisplayName
    parameterValues: {
      integrationAccountId: resourceId(
        Primary_IntegrationAccountResourceGroup,
        'Microsoft.Logic/integrationaccounts',
        Primary_IntegrationAccountName
      )
      integrationAccountUrl: listCallbackURL(
        resourceId(
          Primary_IntegrationAccountResourceGroup,
          'Microsoft.Logic/integrationaccounts',
          Primary_IntegrationAccountName
        ),
        '2019-05-01'
      ).value
    }
  }
}

resource Edifact_Secondary_Connection 'MICROSOFT.WEB/CONNECTIONS@2016-06-01' = {
  name: Edifact_Secondary_Connection_Name
  location: location
  properties: {
    api: {
      id: edifactid
    }
    displayName: Edifact_Secondary_Connection_DisplayName
    parameterValues: {
      integrationAccountId: resourceId('Microsoft.Logic/integrationAccounts', Secondary_IntegrationAccountName)
      integrationAccountUrl: listCallbackURL(resourceId('Microsoft.Logic/integrationAccounts', Secondary_IntegrationAccountName), '2019-05-01').value
    }
  }
}

resource X12_Primary_Connection 'MICROSOFT.WEB/CONNECTIONS@2016-06-01' = {
  name: X12_Primary_Connection_Name
  location: location
  properties: {
    api: {
      id: x12id
    }
    displayName: X12_Primary_Connection_DisplayName
    parameterValues: {
      integrationAccountId: resourceId(
        Primary_IntegrationAccountResourceGroup,
        'Microsoft.Logic/integrationaccounts',
        Primary_IntegrationAccountName
      )
      integrationAccountUrl: listCallbackURL(
        resourceId(
          Primary_IntegrationAccountResourceGroup,
          'Microsoft.Logic/integrationaccounts',
          Primary_IntegrationAccountName
        ),
        '2019-05-01'
      ).value
    }
  }
}

resource X12_Secondary_Connection 'MICROSOFT.WEB/CONNECTIONS@2016-06-01' = {
  name: X12_Secondary_Connection_Name
  location: location
  properties: {
    api: {
      id: x12id
    }
    displayName: X12_Secondary_Connection_DisplayName
    parameterValues: {
      integrationAccountId: resourceId('Microsoft.Logic/integrationAccounts', Secondary_IntegrationAccountName)
      integrationAccountUrl: listCallbackURL(resourceId('Microsoft.Logic/integrationAccounts', Secondary_IntegrationAccountName), '2019-05-01').value
    }
  }
}
