# Copilot instructions

- Keep this repository an Azure-only, reusable reference architecture. Do not add on-premises resources; the hub/on-prem connectivity boundary is owned by another team.
- Keep all environment-specific values in `infra/environments/*.bicepparam`. Do not hardcode network CIDRs, credentials, secret values, tenant IDs, or subscription IDs in Bicep.
- Use abbreviation-based names, required `owner`, `env`, and `cost-center` tags, and exact pinned Azure Verified Module (AVM) versions. Update module pins deliberately and validate them.
- Preserve the `frontDoor` and `appGateway` edge choices, private endpoints, disabled public network access, managed identity, least-privilege RBAC, WAF prevention mode, HTTPS-only, and TLS 1.2-or-higher defaults.
- Store secret values only in Key Vault. App settings may use Key Vault reference syntax; do not place secret values or certificate material in source, parameter files, or GitHub variables.
- Use GitHub Actions OIDC and environment approvals. Do not add long-lived Azure credentials or GitHub Actions secrets for Azure authentication.
- Update the architecture, DNS handoff, IP request, cost, and open-question documentation when changing topology or deployment behavior.
- Validate changed Bicep with `bicep build` and `bicep lint`, run the existing CI checks, and keep changes focused.
