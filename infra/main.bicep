targetScope = 'resourceGroup'

@description('Azure region for all regional resources.')
param location string = resourceGroup().location

@description('Deployment environment.')
@allowed([
  'dev'
  'prod'
])
param environment string

@description('Resource owner tag.')
param owner string

@description('Cost center tag.')
param costCenter string

@description('VNet CIDR. Coordinate this with the network team before deployment.')
param addressSpace string

@description('Use Front Door Premium with Private Link, or Application Gateway WAF_v2.')
@allowed([
  'frontDoor'
  'appGateway'
])
param edgeOption string

@description('Enable App Service zone redundancy. Requires a supported region and sufficient instances.')
param zoneRedundant bool = true

@description('Create and link the private DNS zones managed by this deployment.')
param deployPrivateDnsZones bool = false

@description('Create an Azure Monitor Private Link Scope and private endpoint.')
param deployAmplS bool = false

@description('Versionless Key Vault secret URI for the App Gateway TLS certificate. Required when edgeOption is appGateway.')
@minLength(1)
@secure()
param appGatewayCertificateSecretId string

@description('Optional Azure Monitor private DNS zones to create when deploying AMPLS.')
param azureMonitorPrivateDnsZones array = [
  'privatelink.monitor.azure.com'
  'privatelink.oms.opinsights.azure.com'
  'privatelink.ods.opinsights.azure.com'
  'privatelink.agentsvc.azure-automation.net'
  'privatelink.blob.${az.environment().suffixes.storage}'
]

@description('Optional resource tags. Required tags are applied after these values.')
param additionalTags object = {}

var abbreviations = {
  app: 'app'
  appServicePlan: 'asp'
  appGateway: 'agw'
  frontDoor: 'afd'
  keyVault: 'kv'
  logAnalytics: 'law'
  appInsights: 'appi'
  networkSecurityGroup: 'nsg'
  privateEndpoint: 'pe'
  publicIp: 'pip'
  virtualNetwork: 'vnet'
}

var suffix = '${environment}-${uniqueString(resourceGroup().id)}'
var names = {
  app: take('${abbreviations.app}-${suffix}', 60)
  appServicePlan: take('${abbreviations.appServicePlan}-${suffix}', 40)
  appGateway: take('${abbreviations.appGateway}-${suffix}', 80)
  frontDoor: take('${abbreviations.frontDoor}-${suffix}', 50)
  keyVault: take(replace('${abbreviations.keyVault}-${suffix}', '-', ''), 24)
  logAnalytics: take('${abbreviations.logAnalytics}-${suffix}', 63)
  appInsights: take('${abbreviations.appInsights}-${suffix}', 260)
  virtualNetwork: take('${abbreviations.virtualNetwork}-${suffix}', 64)
}
var tags = union(additionalTags, {
  owner: owner
  env: environment
  'cost-center': costCenter
})

module network './modules/network/main.bicep' = {
  name: 'network-${environment}'
  params: {
    location: location
    addressSpace: addressSpace
    names: names
    tags: tags
    edgeOption: edgeOption
    logAnalyticsWorkspaceId: monitoring.outputs.workspaceId
  }
}

module keyVault './modules/keyvault/main.bicep' = {
  name: 'keyvault-${environment}'
  params: {
    location: location
    name: names.keyVault
    subnetId: network.outputs.privateEndpointSubnetId
    logAnalyticsWorkspaceId: monitoring.outputs.workspaceId
    deployPrivateDnsZones: deployPrivateDnsZones
    tags: tags
  }
  dependsOn: [
    privateDnsZoneLinks
  ]
}

module monitoring './modules/monitoring/main.bicep' = {
  name: 'monitoring-${environment}'
  params: {
    location: location
    logAnalyticsName: names.logAnalytics
    appInsightsName: names.appInsights
    deployAmplS: deployAmplS
    tags: tags
  }
}

module ampls './modules/monitoring/ampls.bicep' = if (deployAmplS) {
  name: 'azure-monitor-private-link-${environment}'
  params: {
    name: take('ampls-${suffix}', 63)
    location: location
    logAnalyticsWorkspaceId: monitoring.outputs.workspaceId
    appInsightsResourceId: resourceId('Microsoft.Insights/components', names.appInsights)
    privateEndpointSubnetId: network.outputs.privateEndpointSubnetId
    virtualNetworkId: network.outputs.virtualNetworkId
    privateDnsZoneNames: azureMonitorPrivateDnsZones
    deployPrivateDnsZones: deployPrivateDnsZones
    tags: tags
  }
}

module appService './modules/appservice/main.bicep' = {
  name: 'appservice-${environment}'
  params: {
    location: location
    name: names.app
    planName: names.appServicePlan
    subnetId: network.outputs.integrationSubnetId
    privateEndpointSubnetId: network.outputs.privateEndpointSubnetId
    keyVaultName: names.keyVault
    appInsightsConnectionString: monitoring.outputs.appInsightsConnectionString
    deployPrivateDnsZones: deployPrivateDnsZones
    logAnalyticsWorkspaceId: monitoring.outputs.workspaceId
    zoneRedundant: zoneRedundant
    tags: tags
  }
  dependsOn: [
    privateDnsZoneLinks
  ]
}

module edge './modules/edge/main.bicep' = {
  name: 'edge-${environment}'
  params: {
    location: location
    edgeOption: edgeOption
    edgeName: edgeOption == 'frontDoor' ? names.frontDoor : names.appGateway
    appName: names.app
    appServiceId: appService.outputs.resourceId
    appGatewaySubnetId: network.outputs.edgeSubnetId
    keyVaultId: keyVault.outputs.resourceId
    appGatewayCertificateSecretId: appGatewayCertificateSecretId
    logAnalyticsWorkspaceId: monitoring.outputs.workspaceId
    tags: tags
  }
}

resource appKeyVaultSecretsUser 'Microsoft.Authorization/roleAssignments@2022-04-01' = {
  name: guid(resourceId('Microsoft.KeyVault/vaults', names.keyVault), 'app-service-key-vault-secrets-user')
  scope: existingKeyVault
  properties: {
    principalId: appService.outputs.principalId
    principalType: 'ServicePrincipal'
    roleDefinitionId: subscriptionResourceId('Microsoft.Authorization/roleDefinitions', '4633458b-17de-408a-b874-0445c86b69e6')
  }
  dependsOn: [
    keyVault
  ]
}

resource existingKeyVault 'Microsoft.KeyVault/vaults@2023-07-01' existing = {
  name: names.keyVault
}

var privateDnsZoneNames = [
  'privatelink.azurewebsites.net'
  'privatelink.vaultcore.azure.net'
]

resource privateDnsZones 'Microsoft.Network/privateDnsZones@2020-06-01' = [
  for zoneName in privateDnsZoneNames: if (deployPrivateDnsZones) {
    name: zoneName
    location: 'global'
    tags: tags
  }
]

resource privateDnsZoneLinks 'Microsoft.Network/privateDnsZones/virtualNetworkLinks@2020-06-01' = [
  for (zoneName, index) in privateDnsZoneNames: if (deployPrivateDnsZones) {
    parent: privateDnsZones[index]
    name: take('${names.virtualNetwork}-link', 80)
    location: 'global'
    properties: {
      registrationEnabled: false
      virtualNetwork: {
        id: network.outputs.virtualNetworkId
      }
    }
  }
]

resource privateDnsZoneDiagnostics 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = [
  for (zoneName, index) in privateDnsZoneNames: if (deployPrivateDnsZones) {
    name: 'to-log-analytics'
    scope: privateDnsZones[index]
    properties: {
      workspaceId: monitoring.outputs.workspaceId
      metrics: [
        {
          category: 'AllMetrics'
          enabled: true
        }
      ]
    }
  }
]

resource app5xxAlert 'Microsoft.Insights/metricAlerts@2018-03-01' = {
  name: take('alert-app-5xx-${environment}', 260)
  location: 'global'
  tags: tags
  properties: {
    description: 'Alert when the App Service reports HTTP 5xx responses.'
    severity: 2
    enabled: true
    evaluationFrequency: 'PT5M'
    windowSize: 'PT5M'
    scopes: [
      appService.outputs.resourceId
    ]
    targetResourceType: 'Microsoft.Web/sites'
    targetResourceRegion: location
    criteria: {
      'odata.type': 'Microsoft.Azure.Monitor.SingleResourceMultipleMetricCriteria'
      allOf: [
        {
          name: 'ServerErrors'
          criterionType: 'StaticThresholdCriterion'
          metricName: 'Http5xx'
          metricNamespace: 'Microsoft.Web/sites'
          operator: 'GreaterThan'
          threshold: 0
          timeAggregation: 'Total'
          skipMetricValidation: true
        }
      ]
    }
    actions: []
  }
}

resource appHealthAlert 'Microsoft.Insights/metricAlerts@2018-03-01' = {
  name: take('alert-app-health-${environment}', 260)
  location: 'global'
  tags: tags
  properties: {
    description: 'Alert when App Service health checks report an unhealthy instance.'
    severity: 1
    enabled: true
    evaluationFrequency: 'PT5M'
    windowSize: 'PT5M'
    scopes: [
      appService.outputs.resourceId
    ]
    targetResourceType: 'Microsoft.Web/sites'
    targetResourceRegion: location
    criteria: {
      'odata.type': 'Microsoft.Azure.Monitor.SingleResourceMultipleMetricCriteria'
      allOf: [
        {
          name: 'AppHealth'
          criterionType: 'StaticThresholdCriterion'
          metricName: 'HealthCheckStatus'
          metricNamespace: 'Microsoft.Web/sites'
          operator: 'LessThan'
          threshold: 100
          timeAggregation: 'Average'
          skipMetricValidation: true
        }
      ]
    }
    actions: []
  }
}

resource appGatewayWafAlert 'Microsoft.Insights/metricAlerts@2018-03-01' = if (edgeOption == 'appGateway') {
  name: take('alert-waf-blocks-${environment}', 260)
  location: 'global'
  tags: tags
  properties: {
    description: 'Alert when Application Gateway WAF blocks requests.'
    severity: 2
    enabled: true
    evaluationFrequency: 'PT5M'
    windowSize: 'PT5M'
    scopes: [
      edge.outputs.edgeResourceId
    ]
    targetResourceType: 'Microsoft.Network/applicationGateways'
    targetResourceRegion: location
    criteria: {
      'odata.type': 'Microsoft.Azure.Monitor.SingleResourceMultipleMetricCriteria'
      allOf: [
        {
          name: 'BlockedRequests'
          criterionType: 'StaticThresholdCriterion'
          metricName: 'BlockedRequests'
          metricNamespace: 'Microsoft.Network/applicationGateways'
          operator: 'GreaterThan'
          threshold: 0
          timeAggregation: 'Total'
          skipMetricValidation: true
        }
      ]
    }
    actions: []
  }
}

resource frontDoorWafAlert 'Microsoft.Insights/metricAlerts@2018-03-01' = if (edgeOption == 'frontDoor') {
  name: take('alert-waf-blocks-${environment}', 260)
  location: 'global'
  tags: tags
  properties: {
    description: 'Alert when Front Door WAF blocks requests.'
    severity: 2
    enabled: true
    evaluationFrequency: 'PT5M'
    windowSize: 'PT5M'
    scopes: [
      edge.outputs.edgeResourceId
    ]
    targetResourceType: 'Microsoft.Cdn/profiles'
    targetResourceRegion: 'global'
    criteria: {
      'odata.type': 'Microsoft.Azure.Monitor.SingleResourceMultipleMetricCriteria'
      allOf: [
        {
          name: 'WafRequests'
          criterionType: 'StaticThresholdCriterion'
          metricName: 'WebApplicationFirewallRequestCount'
          metricNamespace: 'Microsoft.Cdn/profiles'
          operator: 'GreaterThan'
          threshold: 0
          timeAggregation: 'Total'
          dimensions: [
            {
              name: 'Action'
              operator: 'Include'
              values: [
                'Block'
              ]
            }
          ]
          skipMetricValidation: true
        }
      ]
    }
    actions: []
  }
}

resource keyVaultFailureAlert 'Microsoft.Insights/scheduledQueryRules@2023-12-01' = {
  name: take('alert-keyvault-failures-${environment}', 260)
  location: location
  tags: tags
  properties: {
    displayName: 'Key Vault authorization failures (${environment})'
    description: 'Alert when Key Vault audit logs contain failed requests.'
    severity: 2
    enabled: true
    evaluationFrequency: 'PT5M'
    windowSize: 'PT5M'
    scopes: [
      monitoring.outputs.workspaceId
    ]
    targetResourceTypes: [
      'Microsoft.OperationalInsights/workspaces'
    ]
    criteria: {
      allOf: [
        {
          query: 'AzureDiagnostics | where ResourceProvider == "MICROSOFT.KEYVAULT" and Category == "AuditEvent" and ResultSignature != "OK"'
          timeAggregation: 'Count'
          operator: 'GreaterThan'
          threshold: 0
          failingPeriods: {
            numberOfEvaluationPeriods: 1
            minFailingPeriodsToAlert: 1
          }
        }
      ]
    }
    actions: {}
  }
}

output appServicePrivateIp string = appService.outputs.privateEndpointIp
output keyVaultPrivateIp string = keyVault.outputs.privateEndpointIp
