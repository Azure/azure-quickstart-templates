@description('Name of the Integration Account.')
@minLength(1)
@maxLength(80)
param integrationAccountName string = 'IntegrationAccount'

@description('Name of the Logic App.')
@minLength(1)
@maxLength(80)
param logicAppName string = 'XSLTWithParams'

@description('Location of the Logic App.')
param location string = resourceGroup().location

resource integrationAccount 'Microsoft.Logic/integrationAccounts@2019-05-01' = {
  properties: {}
  sku: {
    name: 'Standard'
  }
  name: integrationAccountName
  location: location
}

resource integrationAccountName_map_with_params 'Microsoft.Logic/integrationAccounts/maps@2016-06-01' = {
  parent: integrationAccount
  properties: {
    mapType: 'xslt'
    content: '<?xml version="1.0" encoding="utf-16"?><xsl:stylesheet xmlns:xsl="http://www.w3.org/1999/XSL/Transform" xmlns:input="urn:my-input-variables" xmlns:msxsl="urn:schemas-microsoft-com:xslt" xmlns:var="https://schemas.microsoft.com/BizTalk/2003/var" exclude-result-prefixes="msxsl var s0 userCSharp" version="1.0" xmlns:ns0="https://Integration.Destination" xmlns:s0="https://Integration.Source" xmlns:userCSharp="https://schemas.microsoft.com/BizTalk/2003/userCSharp"><xsl:import href="https://az818438.vo.msecnd.net/functoids/functoidsscript.xslt" /><xsl:output omit-xml-declaration="yes" method="xml" version="1.0" />  <xsl:param name="input:X"></xsl:param><xsl:param name="input:Y"></xsl:param><xsl:template match="/"><xsl:apply-templates select="/s0:Root" /></xsl:template><xsl:template match="/s0:Root"><ns0:Root><Sum><xsl:value-of select="userCSharp:MathAdd($input:X, $input:Y)" /></Sum><Diff><xsl:value-of select="userCSharp:MathSubtract($input:X, $input:Y)" /></Diff><Product><xsl:value-of select="userCSharp:MathMultiply($input:X, $input:Y)" /></Product><Division><xsl:value-of select="userCSharp:MathDivide($input:X, $input:Y)" /></Division></ns0:Root></xsl:template></xsl:stylesheet>'
    contentType: 'application/xml'
  }
  name: 'map-with-params'
}

resource logicApp 'Microsoft.Logic/workflows@2016-06-01' = {
  name: logicAppName
  location: location
  tags: {
    displayName: 'LogicApp'
  }
  properties: {
    state: 'Enabled'
    integrationAccount: {
      id: integrationAccount.id
    }
    definition: {
      '$schema': 'https://schema.management.azure.com/providers/Microsoft.Logic/schemas/2016-06-01/workflowdefinition.json#'
      actions: {
        Response: {
          inputs: {
            body: '@body(\'Transform_XML\')'
            statusCode: 200
          }
          runAfter: {
            Transform_XML: [
              'Succeeded'
            ]
          }
          type: 'Response'
        }
        Transform_XML: {
          inputs: {
            content: '@{triggerBody()}'
            integrationAccount: {
              map: {
                name: 'map-with-params'
              }
            }
            xsltParameters: {
              'input:X': '20'
              'input:Y': '10'
            }
          }
          type: 'Xslt'
        }
      }
      contentVersion: '1.0.0.0'
      outputs: {}
      parameters: {}
      triggers: {
        manual: {
          inputs: {}
          kind: 'Http'
          type: 'Request'
        }
      }
    }
  }
}
