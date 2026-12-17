# Azure architecture and data flow

## Components

```mermaid
flowchart LR
    Client[Internet client] --> Choice{Selected edge}
    Choice -->|frontDoor| FD[Front Door Premium<br/>WAF Prevention]
    Choice -->|appGateway| AG[Application Gateway WAF_v2<br/>dedicated subnet]
    FD -->|HTTPS + Private Link| AppPE[App Service private endpoint]
    AG -->|HTTPS over private VNet path| AppPE
    AppPE --> App[Linux App Service<br/>Premium v3; public access disabled]
    App -->|Regional VNet integration<br/>route all| VNet[Single spoke VNet]
    App -->|Managed identity + RBAC| KVPE[Key Vault private endpoint]
    KVPE --> KV[Key Vault<br/>RBAC; purge protection]
    App --> AI[Workspace-based Application Insights]
    AI --> LAW[Log Analytics workspace]
    App -. optional private monitoring .-> AMPLS[Azure Monitor Private Link Scope]
    AMPLS -. optional .-> LAW
```

The `edgeOption` parameter deploys exactly one public entry point. Front Door is globally distributed and reaches the App Service origin using its managed Private Link connection; its managed endpoint enforces TLS 1.2 or newer. Application Gateway is regional and occupies a dedicated subnet, with a predefined TLS 1.2 policy. Application Gateway requires a versionless Key Vault secret URI for its TLS certificate. For either option the App Service has public network access disabled. The spoke private-endpoint subnet NSG allows the dedicated App Service integration subnet and, only for the Application Gateway choice, the edge subnet; the Front Door managed Private Link connection is separate from the spoke endpoint.

The template contains no database or application-specific backend because no backend service was selected. Connect a future data service through a private endpoint and least-privilege identity/RBAC after its requirements are defined. Hub peering, on-premises routes, and shared DNS forwarding are intentionally documented handoffs, not provisioned resources.

## Request and secret flows

1. A client establishes HTTPS at the selected edge. WAF managed rules run in Prevention mode; rate limits are enabled.
2. The edge reaches the App Service over its private origin path. App Service enforces HTTPS, TLS 1.2 minimum, disabled public network access, and a deny-by-default access-restriction policy.
3. App Service outbound traffic uses regional VNet integration with route-all. The app's system-assigned managed identity retrieves values from Key Vault through its private endpoint using the **Key Vault Secrets User** data role.
4. Secret values remain in Key Vault. The `ExampleSecret` app setting is a sample Key Vault reference only; replace the secret name after provisioning it through an approved secret-management process.
5. App Service, Key Vault, networking, edge, and monitoring resources send supported diagnostic categories and metrics to the workspace. Alerts cover App Service 5xx/health, edge WAF blocks, and Key Vault audit failures.

## Threat model

| Threat | Primary controls | Operational follow-up |
|---|---|---|
| Direct access bypassing the WAF | Public network access disabled; App Service private endpoint; selected edge only | Approve the Front Door Private Link origin connection and verify effective App Service access restrictions |
| Web exploits and abusive request rates | WAF Prevention with managed rules and rate-limit rules; HTTPS-only; TLS 1.2+ | Tune false positives and thresholds against observed traffic |
| Secret disclosure | Key Vault references; system identity; RBAC; no secret values in Bicep/app settings | Create and rotate secrets outside source control; replace sample secret reference |
| Exfiltration or unintended egress | VNet integration with route-all; deny-by-default NSGs | Hub/firewall team to specify approved egress and routes before production |
| Private DNS misconfiguration | Optional managed zones and explicit handoff for externally managed zones | Verify VNet links, records, resolver forwarding, and origin name resolution |
| Loss of auditability | Diagnostic settings, workspace-based Application Insights, alerts | Set workspace retention and alert action groups to organizational requirements |
| Availability or zone failure | Premium v3 plan and optional zone redundancy; health probes and alerts | Select a supported region, adequate App Service instances, and an availability target |

This is a reference design, not a production security certification. Review Azure Policy, network egress, alert actions, recovery objectives, and regional availability with the owning teams before production use.
