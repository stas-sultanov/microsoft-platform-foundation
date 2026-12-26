# Foundation Backlog

## Azure Private DNS: A records backed by Private Traffic Manager

- [ ] Revisit Private Traffic Manager support and decide whether to introduce separate `ResourceSpec` modules for static and profile-backed A records.

The [Private DNS zone module](../src/Azure/resources/Network/privateDnsZones/main.bicep) keeps explicit IPv4 addresses on `2024-06-01` (GA). The `2026-06-01-preview` API for `Microsoft.Network/privateDnsZones/A` adds `trafficManagementProfile.id` as an alternative to `aRecords`. A record set cannot use both.

When revisiting this, check GA availability, consider how to provision and reference the profile, and decide whether one zone needs both kinds of record sets. Preserve the existing static-record scenario.

## Azure Cosmos DB for NoSQL: deferred API review

The [provisioned account](../src/Azure/resources/DocumentDB/databaseAccounts/DefaultProvisionedDocumentDB.bicep) uses `2026-09-01-preview` for `capacityMode: 'Provisioned'` and already supports `Continuous35Days`. The [SQL database](../src/Azure/resources/DocumentDB/databaseAccounts/sqlDatabases/Default.bicep) and [container](../src/Azure/resources/DocumentDB/databaseAccounts/sqlDatabases/containers/Default.bicep) use `2026-07-15` (GA).

### Account

- [ ] Revisit GA when it supports explicit provisioned capacity. Check all account references before switching.
- [ ] Assess per-partition automatic failover (`perPartitionAutomaticFailoverEnabled`) for multi-region accounts with a single write region. Check consistency, SDK, restore and cost implications.
- [ ] Evaluate `backupRetentionLockExpirationTimestamp` for continuous and periodic backups. An active lock can only be extended; plan how to handle redeployments.
- [ ] Review `softDeleteConfiguration` for accidental deletion recovery. Check preview registration, retention, purge protection, name reuse and billing during retention.
- [ ] Consider `enforceHierarchicalPartitionKeyIdLastLevel` only for accounts where every new container can use a hierarchical key ending in `/id`. Check multi-item transaction requirements.

### Account and SQL containers

- [ ] Evaluate [Integrated Embeddings](https://learn.microsoft.com/en-us/azure/cosmos-db/integrated-embeddings) for a concrete AI workload. Consider dedicated `ResourceSpec` modules for account `enableEmbeddingGenerator` and container `vectorEmbeddings[].embeddingSource`. Check vector search, continuous backup, all versions and deletes change feed, managed identity, Foundry model deployment and permissions.
- [ ] Review full-text search customization in `2026-09-01-preview`: `fullTextPolicy.package`, `defaultSpec` and per-path `tokenizer`, `filters`, `stopWordListKind`, `addStopWords` and `removeStopWords`. Preserve existing index and path validation.
- [ ] Reassess other preview-only scenarios separately: materialized views and data masking for containers, and the `partitionMerge` operation for SQL databases and containers.

## Azure Key Vault: cross-tenant access protection

- [ ] Revisit `enableCrossTenantAccessProtection` in the [standard vault module](../src/Azure/resources/KeyVault/vaults/Standard.bicep) once the property is available in a GA API. Verify the behavior for existing vaults and subscription directory transfers before enabling it.

The module sets `tenantId` to the deployment tenant. [Cross-tenant access protection](https://learn.microsoft.com/en-us/azure/templates/microsoft.keyvault/2026-10-01-preview/vaults#vaultproperties) restricts subsequent tenant ID assignments to the subscription's home tenant, including updates outside the module. Once enabled, it cannot be disabled.

## Azure Virtual Network Manager: IPAM pools and static CIDRs

- [ ] Add separate resource modules for `Microsoft.Network/networkManagers/ipamPools` and `Microsoft.Network/networkManagers/ipamPools/staticCidrs`. Cover both known on-premises prefixes and automatic allocation by size (`numberOfIPAddressesToAllocate`).
- [ ] Verify that redeployments preserve the allocated range and that deleting a gateway does not release a range still used by the remote site. Pass the static CIDR's resolved `addressPrefixes` to the [local network gateway](../src/Azure/resources/Network/localNetworkGateways/main.bicep).

In West Europe tests on 2026-12-22 (API `2026-05-01`), setting `ipamPoolPrefixAllocations` on a local network gateway did not allocate addresses, even with BGP or an explicit prefix inside the pool. The pool still listed that prefix as available. A separate static CIDR successfully allocated a /24 for the gateway and remained the owner of the allocation.
