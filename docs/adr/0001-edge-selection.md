# ADR 0001: Select one managed web edge

- Status: Accepted
- Date: 2026-12-17

## Context

The public web application needs a WAF-protected entry point, while its App Service origin must not be publicly reachable. Front Door Premium and Application Gateway have different locality, operations, and cost characteristics.

## Decision

Expose the choice as the required `edgeOption` parameter with `frontDoor` and `appGateway` values. Deploy Front Door Premium with WAF and a Private Link origin for `frontDoor`; deploy Application Gateway WAF_v2 on its dedicated subnet for `appGateway`. Do not deploy both as a default chain. In both cases App Service public network access is disabled and it has a private endpoint.

## Consequences

- The caller must select one edge and budget for its distinct usage model.
- Front Door Private Link origin connectivity may require approval of the generated private endpoint connection in the App Service tenant/subscription.
- Application Gateway requires an existing certificate in Key Vault, referenced by a versionless secret URI, and its identity needs Key Vault Secrets User.
- The product hostname, DNS cutover, certificate lifecycle, and health endpoint (`/health`) must be supplied/verified before production.
- Changing `edgeOption` in incremental deployments does not remove resources from the previously selected branch. Perform a reviewed cleanup or deploy into a clean resource group when switching.

## Alternatives considered

- Public App Service origin protected only by source IP restrictions: rejected because the requirement is a private backend and public network access disabled.
- Deploy both edges as a permanent chain: rejected because it adds cost and failure modes without a stated requirement.
- Hub/on-premises connectivity in this template: rejected because it is owned by another team.
