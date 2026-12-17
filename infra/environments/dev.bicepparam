using '../main.bicep'

param environment = 'dev'
param owner = 'REPLACE-WITH-TEAM-OWNER'
param costCenter = 'REPLACE-WITH-COST-CENTER'
param addressSpace = '10.20.0.0/22'
param edgeOption = 'frontDoor'
param zoneRedundant = false
param deployPrivateDnsZones = false
param deployAmplS = false
param appGatewayCertificateSecretId = 'https://REPLACE-WITH-VAULT.vault.azure.net/secrets/REPLACE-WITH-CERTIFICATE-NAME'
