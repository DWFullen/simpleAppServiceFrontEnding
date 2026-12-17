# Azure App Service front-ending reference

This repository scaffolds an Azure-only, reusable Bicep architecture for a public web application whose App Service origin and Key Vault are private. It deploys infrastructure only, not application code; deploy an app that implements the configured `/health` endpoint before enabling production health checks. It does not deploy an on-premises network, hub, or database.

## Prerequisites checklist

- [ ] Azure subscription and resource group in a region supporting Premium v3 App Service, the selected edge, Private Link, and (if enabled) zone redundancy.
- [ ] Contributor permissions on the target resource group and permission to create role assignments. The deployment identity needs `Microsoft.Authorization/roleAssignments/write`.
- [ ] Resource providers registered as needed: `Microsoft.Web`, `Microsoft.Network`, `Microsoft.KeyVault`, `Microsoft.Insights`, `Microsoft.OperationalInsights`, `Microsoft.Cdn`, and `Microsoft.ManagedIdentity`.
- [ ] A network-team-approved non-overlapping VNet range of at least `/22`; replace the example ranges in the environment parameter files before deployment.
- [ ] Required `owner`, `env`, and `cost-center` values updated from placeholders.
- [ ] A decision on `frontDoor` versus `appGateway`. For App Gateway, provision a TLS certificate in Key Vault and set a versionless certificate secret URI in `appGatewayCertificateSecretId`.
- [ ] A private DNS owner. Set `deployPrivateDnsZones=true` only if this deployment is authorized to create and link the zones; otherwise have the DNS owner prepare the zones and links.
- [ ] For GitHub deployment: configure the `infrastructure-preview` and `production` environments, set environment variables `AZURE_CLIENT_ID`, `AZURE_TENANT_ID`, and `AZURE_SUBSCRIPTION_ID` in both; set `AZURE_DEV_RESOURCE_GROUP` in preview and `AZURE_PROD_RESOURCE_GROUP` in production; and configure federated OIDC credentials. Do not configure long-lived Azure client secrets. Add required reviewers to the `production` environment.
- [ ] Configure alert action groups and operational ownership after deployment. The scaffold creates alert rules but does not choose recipients.

## Deploy locally

Install Azure CLI and Bicep, authenticate with `az login`, select the subscription, and ensure the resource group exists. Review the selected parameters and deploy with:

```bash
az deployment group what-if \
  --resource-group <resource-group> \
  --template-file infra/main.bicep \
  --parameters infra/environments/dev.bicepparam

az deployment group create \
  --name app-service-reference-dev \
  --resource-group <resource-group> \
  --template-file infra/main.bicep \
  --parameters infra/environments/dev.bicepparam
```

`infra/environments/dev.bicepparam` and `prod.bicepparam` contain example values only. Replace CIDRs with allocated ranges, owner/cost-center placeholders, and the example certificate URI before selecting `appGateway`. The certificate URI is required and must identify an existing Key Vault certificate secret. Deploy the edge choice into a clean resource group or explicitly review cleanup when switching between edge options; incremental deployments do not delete resources from the previously selected branch.

The deployment outputs the App Service and Key Vault private endpoint IPs. App Service and Key Vault private DNS zone groups are created only when `deployPrivateDnsZones=true`; without managed or pre-existing zones and VNet links, private endpoint names will not resolve correctly. The optional AMPLS endpoint uses the supplied Azure Monitor zones, which must already exist and be linked when `deployPrivateDnsZones=false`.

## CI/CD

`.github/workflows/infra.yml` builds and lints Bicep, runs PSRule for Azure, and uses OIDC for PR what-if and main-branch deployment. Production deployment approval is controlled by the GitHub `production` environment. Configure federated credentials and environment variables before enabling these jobs. `.github/workflows/codeql.yml` analyzes GitHub Actions, and Dependabot checks GitHub Actions dependencies monthly.

## Documentation

- [Architecture and threat model](docs/architecture.md)
- [Edge selection ADR](docs/adr/0001-edge-selection.md)
- [Cost comparison](docs/cost-estimate.md)
- [IP range request](docs/ip-range-request.md)
- [Private DNS handoff](docs/private-dns-handoff.md)
- [Open questions and Azure Policy suggestions](docs/open-questions.md)