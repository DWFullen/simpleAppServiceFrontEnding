param location string
param name string
param subnetId string
param tags object
param deployPrivateDnsZones bool
param logAnalyticsWorkspaceId string

module vault 'br/public:avm/res/key-vault/vault:0.13.3' = {
  name: 'avm-key-vault'
  params: {
    name: name
    location: location
    sku: 'standard'
    enableRbacAuthorization: true
    enableSoftDelete: true
    softDeleteRetentionInDays: 90
    enablePurgeProtection: true
    publicNetworkAccess: 'Disabled'
    enableTelemetry: false
    tags: tags
  }
}

resource privateEndpoint 'Microsoft.Network/privateEndpoints@2023-09-01' = {
  name: take('pe-kv-${uniqueString(resourceGroup().id)}', 80)
  location: location
  tags: tags
  properties: {
    subnet: {
      id: subnetId
    }
    privateLinkServiceConnections: [
      {
        name: 'key-vault'
        properties: {
          privateLinkServiceId: vault.outputs.resourceId
          groupIds: [
            'vault'
          ]
          requestMessage: 'Private endpoint for the application Key Vault.'
        }
      }
    ]
  }
}

resource privateDnsZoneGroup 'Microsoft.Network/privateEndpoints/privateDnsZoneGroups@2023-09-01' = if (deployPrivateDnsZones) {
  parent: privateEndpoint
  name: 'default'
  properties: {
    privateDnsZoneConfigs: [
      {
        name: 'key-vault'
        properties: {
          privateDnsZoneId: resourceId('Microsoft.Network/privateDnsZones', 'privatelink.vaultcore.azure.net')
        }
      }
    ]
  }
}

resource vaultExisting 'Microsoft.KeyVault/vaults@2023-07-01' existing = {
  name: name
}

resource vaultDiagnostics 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = {
  name: 'to-log-analytics'
  scope: vaultExisting
  properties: {
    workspaceId: logAnalyticsWorkspaceId
    logs: [
      {
        category: 'AuditEvent'
        enabled: true
      }
    ]
    metrics: [
      {
        category: 'AllMetrics'
        enabled: true
      }
    ]
  }
  dependsOn: [
    vault
  ]
}

resource privateEndpointExisting 'Microsoft.Network/privateEndpoints@2023-09-01' existing = {
  name: privateEndpoint.name
}

resource privateEndpointDiagnostics 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = {
  name: 'to-log-analytics'
  scope: privateEndpointExisting
  properties: {
    workspaceId: logAnalyticsWorkspaceId
    metrics: [
      {
        category: 'AllMetrics'
        enabled: true
      }
    ]
  }
}

output resourceId string = vault.outputs.resourceId
output privateEndpointIp string = privateEndpoint.properties.customDnsConfigs[0].ipAddresses[0]
