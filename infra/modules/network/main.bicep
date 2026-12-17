param location string
param addressSpace string
param names object
param tags object
param edgeOption string
param logAnalyticsWorkspaceId string

var integrationPrefix = cidrSubnet(addressSpace, 26, 0)
var privateEndpointPrefix = cidrSubnet(addressSpace, 26, 1)
var edgePrefix = cidrSubnet(addressSpace, 24, 2)

resource integrationNsg 'Microsoft.Network/networkSecurityGroups@2023-09-01' = {
  name: take('nsg-appint-${uniqueString(resourceGroup().id)}', 80)
  location: location
  tags: tags
  properties: {
    securityRules: [
      {
        name: 'DenyAllInbound'
        properties: {
          priority: 4095
          direction: 'Inbound'
          access: 'Deny'
          protocol: '*'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '*'
        }
      }
      {
        name: 'AllowVnetOutbound'
        properties: {
          priority: 1000
          direction: 'Outbound'
          access: 'Allow'
          protocol: '*'
          sourceAddressPrefix: 'VirtualNetwork'
          sourcePortRange: '*'
          destinationAddressPrefix: 'VirtualNetwork'
          destinationPortRange: '*'
        }
      }
      {
        name: 'AllowAzureDns'
        properties: {
          priority: 1020
          direction: 'Outbound'
          access: 'Allow'
          protocol: '*'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          destinationAddressPrefix: 'AzurePlatformDNS'
          destinationPortRange: '53'
        }
      }
      {
        name: 'AllowAzureMonitorHttps'
        properties: {
          priority: 1050
          direction: 'Outbound'
          access: 'Allow'
          protocol: 'Tcp'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          destinationAddressPrefix: 'AzureMonitor'
          destinationPortRange: '443'
        }
      }
      {
        name: 'AllowAzureDns'
        properties: {
          priority: 1020
          direction: 'Outbound'
          access: 'Allow'
          protocol: '*'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          destinationAddressPrefix: 'AzurePlatformDNS'
          destinationPortRange: '53'
        }
      }
      {
        name: 'DenyInternetOutbound'
        properties: {
          priority: 4095
          direction: 'Outbound'
          access: 'Deny'
          protocol: '*'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          destinationAddressPrefix: 'Internet'
          destinationPortRange: '*'
        }
      }
    ]
  }
}

resource privateEndpointNsg 'Microsoft.Network/networkSecurityGroups@2023-09-01' = {
  name: take('nsg-privateendpoint-${uniqueString(resourceGroup().id)}', 80)
  location: location
  tags: tags
  properties: {
    securityRules: concat(
      [
        {
          name: 'AllowAppServiceIntegrationInbound'
          properties: {
            priority: 1000
            direction: 'Inbound'
            access: 'Allow'
            protocol: '*'
            sourceAddressPrefix: integrationPrefix
            sourcePortRange: '*'
            destinationAddressPrefix: privateEndpointPrefix
            destinationPortRange: '*'
          }
        }
      ],
      edgeOption == 'appGateway'
        ? [
            {
              name: 'AllowApplicationGatewayInbound'
              properties: {
                priority: 1010
                direction: 'Inbound'
                access: 'Allow'
                protocol: '*'
                sourceAddressPrefix: edgePrefix
                sourcePortRange: '*'
                destinationAddressPrefix: privateEndpointPrefix
                destinationPortRange: '*'
              }
            }
          ]
        : [],
      [
        {
          name: 'DenyAllInbound'
          properties: {
            priority: 4095
            direction: 'Inbound'
            access: 'Deny'
            protocol: '*'
            sourceAddressPrefix: '*'
            sourcePortRange: '*'
            destinationAddressPrefix: '*'
            destinationPortRange: '*'
          }
        }
        {
          name: 'AllowVnetOutbound'
          properties: {
            priority: 1000
            direction: 'Outbound'
            access: 'Allow'
            protocol: '*'
            sourceAddressPrefix: 'VirtualNetwork'
            sourcePortRange: '*'
            destinationAddressPrefix: 'VirtualNetwork'
            destinationPortRange: '*'
          }
        }
        {
          name: 'DenyInternetOutbound'
          properties: {
            priority: 4095
            direction: 'Outbound'
            access: 'Deny'
            protocol: '*'
            sourceAddressPrefix: '*'
            sourcePortRange: '*'
            destinationAddressPrefix: 'Internet'
            destinationPortRange: '*'
          }
        }
      ]
    )
  }
}

resource edgeNsg 'Microsoft.Network/networkSecurityGroups@2023-09-01' = {
  name: take('nsg-edge-${uniqueString(resourceGroup().id)}', 80)
  location: location
  tags: tags
  properties: {
    securityRules: [
      {
        name: 'AllowGatewayManager'
        properties: {
          priority: 900
          direction: 'Inbound'
          access: 'Allow'
          protocol: 'Tcp'
          sourceAddressPrefix: 'GatewayManager'
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '65200-65535'
        }
      }
      {
        name: 'AllowAzureLoadBalancer'
        properties: {
          priority: 950
          direction: 'Inbound'
          access: 'Allow'
          protocol: '*'
          sourceAddressPrefix: 'AzureLoadBalancer'
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '*'
        }
      }
      {
        name: 'AllowHttpsInbound'
        properties: {
          priority: 1000
          direction: 'Inbound'
          access: 'Allow'
          protocol: 'Tcp'
          sourceAddressPrefix: 'Internet'
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '443'
        }
      }
      {
        name: 'AllowVnetOutbound'
        properties: {
          priority: 1000
          direction: 'Outbound'
          access: 'Allow'
          protocol: '*'
          sourceAddressPrefix: 'VirtualNetwork'
          sourcePortRange: '*'
          destinationAddressPrefix: 'VirtualNetwork'
          destinationPortRange: '*'
        }
      }
      {
        name: 'AllowAzureDns'
        properties: {
          priority: 1020
          direction: 'Outbound'
          access: 'Allow'
          protocol: '*'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          destinationAddressPrefix: 'AzurePlatformDNS'
          destinationPortRange: '53'
        }
      }
      {
        name: 'AllowRequiredInternetOutbound'
        properties: {
          priority: 1050
          direction: 'Outbound'
          access: 'Allow'
          protocol: 'Tcp'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          destinationAddressPrefix: 'Internet'
          destinationPortRanges: [
            '80'
            '443'
          ]
        }
      }
      {
        name: 'DenyAllInbound'
        properties: {
          priority: 4095
          direction: 'Inbound'
          access: 'Deny'
          protocol: '*'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          destinationAddressPrefix: '*'
          destinationPortRange: '*'
        }
      }
      {
        name: 'DenyInternetOutbound'
        properties: {
          priority: 4095
          direction: 'Outbound'
          access: 'Deny'
          protocol: '*'
          sourceAddressPrefix: '*'
          sourcePortRange: '*'
          destinationAddressPrefix: 'Internet'
          destinationPortRange: '*'
        }
      }
    ]
  }
}

module virtualNetwork 'br/public:avm/res/network/virtual-network:0.10.2' = {
  name: 'avm-virtual-network'
  params: {
    name: names.virtualNetwork
    location: location
    addressPrefixes: [
      addressSpace
    ]
    tags: tags
    enableTelemetry: false
    subnets: [
      {
        name: 'snet-private-endpoints'
        addressPrefix: privateEndpointPrefix
        networkSecurityGroupResourceId: privateEndpointNsg.id
        privateEndpointNetworkPolicies: 'NetworkSecurityGroupEnabled'
      }
      {
        name: 'snet-appservice-integration'
        addressPrefix: integrationPrefix
        networkSecurityGroupResourceId: integrationNsg.id
        delegation: [
          {
            name: 'appServiceDelegation'
            properties: {
              serviceName: 'Microsoft.Web/serverFarms'
            }
          }
        ]
      }
      {
        name: 'snet-edge'
        addressPrefix: edgePrefix
        networkSecurityGroupResourceId: edgeNsg.id
      }
    ]
  }
}

output virtualNetworkId string = resourceId('Microsoft.Network/virtualNetworks', names.virtualNetwork)
output privateEndpointSubnetId string = resourceId('Microsoft.Network/virtualNetworks/subnets', names.virtualNetwork, 'snet-private-endpoints')
output integrationSubnetId string = resourceId('Microsoft.Network/virtualNetworks/subnets', names.virtualNetwork, 'snet-appservice-integration')
output edgeSubnetId string = resourceId('Microsoft.Network/virtualNetworks/subnets', names.virtualNetwork, 'snet-edge')
output edgeSubnetPrefix string = edgePrefix
output virtualNetworkSecurityGroupIds array = [
  integrationNsg.id
  privateEndpointNsg.id
  edgeNsg.id
]

resource vnetExisting 'Microsoft.Network/virtualNetworks@2023-09-01' existing = {
  name: names.virtualNetwork
}

resource vnetDiagnostics 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = {
  name: 'to-log-analytics'
  scope: vnetExisting
  properties: {
    workspaceId: logAnalyticsWorkspaceId
    logs: [
      {
        categoryGroup: 'allLogs'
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
    virtualNetwork
  ]
}

resource integrationNsgExisting 'Microsoft.Network/networkSecurityGroups@2023-09-01' existing = {
  name: integrationNsg.name
}

resource integrationNsgDiagnostics 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = {
  name: 'to-log-analytics'
  scope: integrationNsgExisting
  properties: {
    workspaceId: logAnalyticsWorkspaceId
    logs: [
      {
        category: 'NetworkSecurityGroupEvent'
        enabled: true
      }
      {
        category: 'NetworkSecurityGroupRuleCounter'
        enabled: true
      }
    ]
  }
}

resource privateEndpointNsgExisting 'Microsoft.Network/networkSecurityGroups@2023-09-01' existing = {
  name: privateEndpointNsg.name
}

resource privateEndpointNsgDiagnostics 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = {
  name: 'to-log-analytics'
  scope: privateEndpointNsgExisting
  properties: {
    workspaceId: logAnalyticsWorkspaceId
    logs: [
      {
        category: 'NetworkSecurityGroupEvent'
        enabled: true
      }
      {
        category: 'NetworkSecurityGroupRuleCounter'
        enabled: true
      }
    ]
  }
}

resource edgeNsgExisting 'Microsoft.Network/networkSecurityGroups@2023-09-01' existing = {
  name: edgeNsg.name
}

resource edgeNsgDiagnostics 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = {
  name: 'to-log-analytics'
  scope: edgeNsgExisting
  properties: {
    workspaceId: logAnalyticsWorkspaceId
    logs: [
      {
        category: 'NetworkSecurityGroupEvent'
        enabled: true
      }
      {
        category: 'NetworkSecurityGroupRuleCounter'
        enabled: true
      }
    ]
  }
}
