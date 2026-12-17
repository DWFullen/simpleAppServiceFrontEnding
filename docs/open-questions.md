# Open questions before production

- Which non-overlapping VNet CIDR and subnet growth allowance will the network team allocate?
- Who owns private DNS zones, VNet links, conditional forwarding, and the Azure/on-premises resolver path?
- Is Front Door Premium or regional Application Gateway WAF_v2 the approved public edge? Which custom domain, TLS certificate, and WAF tuning owner applies?
- What backend/data service is required, and which private endpoint, identity, RBAC role, and egress destinations should be added?
- What are the approved outbound routes/firewall policy for App Service route-all and Azure platform dependencies?
- Which region, availability target, App Service instance count, and zone-redundancy support are required?
- Which alert action group, notification schedule, Log Analytics retention, and diagnostic volume budget should be used?
- Who provisions, rotates, and approves Key Vault secrets and the App Gateway TLS certificate?
- Should optional Azure Monitor Private Link Scope be enabled, and which Azure Monitor private DNS zones/services are in scope?
- What production deployment resource group and GitHub environment approvers/OIDC federated credentials should be configured?

## Azure Policy suggestions

Assign or adapt Azure Policy initiatives at the subscription/resource-group boundary to:

- Deny or audit App Service sites unless `publicNetworkAccess` is `Disabled`, HTTPS-only is enabled, and minimum TLS is 1.2.
- Deny or audit Key Vault unless public network access is disabled, RBAC authorization and purge protection are enabled, and soft delete is retained.
- Require private endpoints for App Service and Key Vault and audit missing private DNS zone groups.
- Require diagnostic settings to the approved Log Analytics workspace and required `owner`, `env`, and `cost-center` tags.
- Audit WAF policies unless they are enabled in Prevention mode with approved managed rules.

Use the built-in Azure Policy definitions for App Service and Key Vault public network access where available in the target cloud, and test assignments in `DoNotEnforce`/audit mode before enforcement. Keep policy exclusions narrow, documented, time-limited, and approved by the security owner.
