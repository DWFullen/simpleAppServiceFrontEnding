# Private DNS handoff

Agree on zone ownership and resolver topology before enabling private DNS resources. Set `deployPrivateDnsZones=true` only when this deployment is authorized to create and link the listed zones. Otherwise, the DNS owner must pre-create the zones and VNet links before deployment. The owner must create App Service and Key Vault records from the emitted private endpoint IPs after deployment (the private endpoint DNS zone groups are created only when the deployment owns the zones). Azure Monitor endpoint zone groups create records in the provided zones when AMPLS is enabled. An endpoint without working private DNS is not a usable private origin.

## Zones and records

| Zone | Service | Expected records |
|---|---|---|
| `privatelink.azurewebsites.net` | App Service inbound private endpoint | App hostname (`<app>.privatelink.azurewebsites.net`) and SCM/Kudu hostname as provisioned by Azure |
| `privatelink.vaultcore.azure.net` | Key Vault | Vault hostname (`<vault>.privatelink.vaultcore.azure.net`) |
| `privatelink.monitor.azure.com` | Azure Monitor Private Link Scope, when enabled | Monitor private endpoint records for regional/global ingestion and query endpoints |
| `privatelink.oms.opinsights.azure.com` | Log Analytics, when AMPLS enabled | Workspace query endpoints |
| `privatelink.ods.opinsights.azure.com` | Log Analytics data collection, when AMPLS enabled | Workspace data ingestion endpoints |
| `privatelink.agentsvc.azure-automation.net` | Azure Monitor agents, when AMPLS enabled | Agent service endpoints |

The AMPLS module accepts the Azure Monitor zone list as `azureMonitorPrivateDnsZones`. Validate the complete current zone list against Azure Monitor Private Link documentation and the services in scope; additional services can require additional zones (for example, Azure Storage blob endpoints for agent artifacts).

## Handoff responsibilities

- Confirm whether central DNS or this deployment owns zone creation, links, and record lifecycle.
- For centrally managed zones, create VNet links to the spoke and permit the application subnet and edge subnet to resolve private endpoint names.
- If clients use custom DNS, configure conditional forwarding for the private-link zones to Azure DNS Private Resolver or the approved forwarder path. Do not forward the public service zones indiscriminately.
- Ensure connected hub/on-prem resolvers can resolve private endpoint records through the agreed forwarding chain; the hub/on-prem configuration is explicitly out of scope here.
- Verify that the App Service default hostname resolves to the private endpoint IP from the Application Gateway subnet and that Key Vault resolves privately from App Service VNet integration.
- For Front Door, approve its Private Link origin connection when Azure presents it; this is separate from the App Service inbound private endpoint and private DNS record.
- Keep public DNS for the chosen application hostname pointed at the selected edge, not directly at App Service.

After deployment, validate A records and connectivity from each required VNet path, confirm the public App Service endpoint is unavailable, and record the DNS zone/resource owners and change process.
