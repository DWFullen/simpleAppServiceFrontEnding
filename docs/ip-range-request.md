# Network address request

Request a **single non-overlapping spoke VNet CIDR of at least `/22`** for the current subnet layout. The Bicep receives this as `addressSpace` and derives subnet prefixes using `cidrSubnet`; no CIDR is embedded in the network module.

| Subnet | Derived size | Purpose and sizing notes |
|---|---:|---|
| `snet-appservice-integration` | `/26` | App Service regional VNet integration; reserve 64 addresses for scale and platform allocations |
| `snet-private-endpoints` | `/26` | App Service, Key Vault, and optional Azure Monitor private endpoints; increase when endpoint count/growth warrants |
| `snet-edge` | `/24` | Dedicated Application Gateway subnet. Reserved even when Front Door is selected, so the edge option can be changed only after reviewing address and resource consequences |

The `/22` allocation leaves room for these derived ranges and future expansion. Confirm the exact subnet boundaries produced by the selected VNet CIDR before allocation. Do not use the example ranges in `dev.bicepparam` or `prod.bicepparam` without written approval.

The address owner must verify no overlap with:

- Existing hub, spoke, shared-services, VPN, ExpressRoute, partner, and on-premises networks.
- Planned peering, disaster-recovery, and future environment ranges.
- Any IP ranges used by the connected DNS resolvers and shared network appliances.

For growth, request a larger contiguous range now where possible; VNet address spaces can be expanded, but existing subnet boundaries and connected-network overlap must be reviewed. App Service integration needs a delegated subnet and adequate spare addresses; Private Endpoint subnet capacity should account for one address per endpoint plus planned services. Application Gateway requires a dedicated subnet and should not share it with private endpoints or App Service integration.

The network team owns CIDR allocation and hub connectivity. This repository does not create hub peering, routes, a firewall, VPN, or ExpressRoute.
