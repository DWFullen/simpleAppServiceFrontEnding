# Cost estimate: Front Door versus Application Gateway

This comparison is directional, not a quote. Azure prices vary by region, currency, traffic, WAF policy, data retention, and purchase agreement. Use the [Azure Pricing Calculator](https://azure.microsoft.com/pricing/calculator/) with the target region and traffic profile before approval.

| Cost driver | Front Door Premium (`frontDoor`) | Application Gateway WAF_v2 (`appGateway`) |
|---|---|---|
| Edge baseline | Premium profile and endpoint; typically higher fixed entry tier | WAF_v2 gateway capacity/instances plus associated public IP |
| Traffic | Requests, outbound data transfer, and Private Link origin traffic | Capacity units, compute capacity, processed data, and outbound transfer |
| WAF | Premium WAF policy and request volume | WAF_v2 policy and gateway capacity |
| Network | Private Link data processing and cross-region transfer may apply | Dedicated subnet and public IP; private VNet transfer |
| Operations | Global edge configuration and custom-domain/certificate management | Regional gateway sizing, autoscale/capacity, and certificate integration |
| Best fit | Global audience, edge acceleration, multi-region expansion | Regional ingress, private VNet integration, and application-level routing control |

Common costs in both variants include the Premium v3 App Service plan (two workers in this scaffold), Key Vault operations, Log Analytics ingestion/retention, Application Insights telemetry, private endpoints, and any egress/firewall services added by the hub team. `zoneRedundant` is configurable; App Service worker count and regional support affect availability and spend.

For an estimate, record monthly requests, average response bytes, expected outbound GB, peak concurrent sessions, WAF request volume, expected diagnostic GB/day, retention days, and required availability. Compare one public edge only; do not add Front Door and Application Gateway costs together unless a deliberate chained design is adopted.
