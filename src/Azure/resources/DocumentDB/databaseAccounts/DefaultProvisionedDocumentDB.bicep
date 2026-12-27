metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.DocumentDB/databaseAccounts resource for a new Azure Cosmos DB for NoSQL account.

Decisions:
- Use the "Default" create mode.
- Use the "GlobalDocumentDB" account kind with the Standard offer.
- Use provisioned throughput with an optional account-wide limit.
- Require an explicit backup mode.
- Require periodic backup settings and allow continuous backup settings to be omitted.
- Require an explicit consistency level with staleness limits only for bounded staleness.
- Require an explicit choice of whether to enforce hierarchical partition keys ending in "/id" for new containers.
- Require a list of distinct regions starting with the account location.
- Assign failover priorities in list order, starting at zero.
- Require an explicit per-partition automatic failover setting.
- Require an explicit zone redundancy setting for each region.
'''
metadata kind = 'ResourceSpec'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../Authorization/roleAssignments/library.bicep'

import * as Common from '../../library.bicep'

import * as InsightsDiagnosticSettings from '../../Insights/diagnosticSettings/library.bicep'

/* TYPES */

@description('A geo-replication location.')
@sealed()
type Location = {
	@description('Specifies whether zone redundancy is enabled for this region.')
	isZoneRedundant: bool
	@description('The region name.')
	locationName: string
}

@description('A subnet allowed to access the account through a virtual network service endpoint.')
@sealed()
type VirtualNetworkRule = {
	@description('The ID of the Microsoft.Network/virtualNetworks/subnets resource.')
	id: string
	@description('Specifies whether the rule can be created before the subnet has a Cosmos DB service endpoint.')
	ignoreMissingVNetServiceEndpoint: bool
}

/* TYPES - BACKUP */

@description('The account backup policy.')
@discriminator('type')
type BackupPolicy =
	| BackupPolicyContinuous
	| BackupPolicyPeriodic

@description('The continuous backup policy.')
@sealed()
type BackupPolicyContinuous = {
	@description('The continuous backup settings.')
	@sealed()
	continuousModeProperties: {
		@description('The continuous backup retention tier.')
		tier:
			| 'Continuous7Days'
			| 'Continuous30Days'
			| 'Continuous35Days'
			| null
	}?
	@description('The backup mode.')
	type: 'Continuous'
}

@description('The periodic backup policy.')
@sealed()
type BackupPolicyPeriodic = {
	@description('The periodic backup settings.')
	@sealed()
	@validate(
		value =>
			(value.?backupRetentionIntervalInHours ?? 8) * 60 >= 2 * (value.?backupIntervalInMinutes ?? 240),
		'The backup retention period must be at least twice the backup interval.'
	)
	periodicModeProperties: {
		@description('The interval in minutes between backups. The default is 240 minutes.')
		@minValue(60)
		@maxValue(1440)
		backupIntervalInMinutes: int?
		@description('The backup retention period in hours. The default is 8 hours.')
		@minValue(2)
		@maxValue(720)
		backupRetentionIntervalInHours: int?
		@description('The storage redundancy for periodic backups.')
		backupStorageRedundancy:
			| 'Geo'
			| 'Local'
			| 'Zone'
			| null
	}
	@description('The backup mode.')
	type: 'Periodic'
}

/* TYPES - CONSISTENCY */

@description('The account consistency policy.')
@discriminator('defaultConsistencyLevel')
type ConsistencyPolicy =
	| ConsistencyPolicyBoundedStaleness
	| ConsistencyPolicyConsistentPrefix
	| ConsistencyPolicyEventual
	| ConsistencyPolicySession
	| ConsistencyPolicyStrong

@description('The bounded staleness consistency policy.')
@sealed()
type ConsistencyPolicyBoundedStaleness = {
	@description('The level.')
	defaultConsistencyLevel: 'BoundedStaleness'
	@description('The maximum staleness interval in seconds.')
	@minValue(5)
	@maxValue(86400)
	maxIntervalInSeconds: int
	@description('The maximum number of stale writes.')
	@minValue(10)
	@maxValue(2147483647)
	maxStalenessPrefix: int
}

@description('The consistent prefix consistency policy.')
@sealed()
type ConsistencyPolicyConsistentPrefix = {
	@description('The level.')
	defaultConsistencyLevel: 'ConsistentPrefix'
}

@description('The eventual consistency policy.')
@sealed()
type ConsistencyPolicyEventual = {
	@description('The level.')
	defaultConsistencyLevel: 'Eventual'
}

@description('The session consistency policy.')
@sealed()
type ConsistencyPolicySession = {
	@description('The level.')
	defaultConsistencyLevel: 'Session'
}

@description('The strong consistency policy.')
@sealed()
type ConsistencyPolicyStrong = {
	@description('The level.')
	defaultConsistencyLevel: 'Strong'
}

/* FUNCTIONS */

@description('Checks the bounded staleness limits for an account with multiple locations.')
func IsValidMultiRegionBoundedStaleness(
	policy ConsistencyPolicyBoundedStaleness
) bool =>
	policy.maxIntervalInSeconds >= 300 && policy.maxStalenessPrefix >= 100000

/* PARAMETERS */

@description('The extensions settings.')
@sealed()
param extensions {
	@sealed()
	Authorization: {
		roleAssignments: AuthorizationRoleAssignments.ResourceInput[]
	}?
	@sealed()
	Insights: {
		diagnosticSettings: InsightsDiagnosticSettings.Resource[]
	}
}

@description('The resource settings.')
@sealed()
@validate(
	value =>
		sys.length(sys.filter(
			sys.take(
				value.properties.locations,
				1
			),
			item =>
				item.locationName == value.location
		)) == 1,
	'The first location must match settings.location.'
)
param settings {
	@description('The identity.')
	identity: Common.Identity
	@description('The geo-location.')
	location: string
	@description('The name.')
	@minLength(3)
	@maxLength(44)
	name: string
	@description('The configurable properties.')
	@sealed()
	@validate(
		value =>
			value.perPartitionAutomaticFailoverEnabled
				? sys.length(value.locations) >= 2 && value.consistencyPolicy.defaultConsistencyLevel != 'BoundedStaleness'
				: value.consistencyPolicy.defaultConsistencyLevel == 'BoundedStaleness' && sys.length(value.locations) > 1
						? IsValidMultiRegionBoundedStaleness(value.consistencyPolicy)
						: true,
		'''
When perPartitionAutomaticFailoverEnabled is true, locations must contain at least two regions and defaultConsistencyLevel must not be "BoundedStaleness".
When defaultConsistencyLevel is "BoundedStaleness" and locations contains multiple locations, maxIntervalInSeconds must be at least 300 and maxStalenessPrefix must be at least 100000.
'''
	)
	properties: {
		@description('The policy for taking backups on an account.')
		backupPolicy: BackupPolicy
		@description('Properties related to capacity enforcement on an account.')
		capacity: resourceInput<'Microsoft.DocumentDB/databaseAccounts@2026-07-15'>.properties.capacity?
		@description('The consistency policy.')
		consistencyPolicy: ConsistencyPolicy
		@description('Specifies whether all new containers must use a hierarchical partition key ending in "/id". This prevents multiple items from sharing a logical partition for transactional batches.')
		enforceHierarchicalPartitionKeyIdLastLevel: bool
		@description('List of IpRules.')
		ipRules: resourceInput<'Microsoft.DocumentDB/databaseAccounts@2026-07-15'>.properties.ipRules?
		@description('Specifies whether virtual network rules are enforced.')
		isVirtualNetworkFilterEnabled: bool
		@description('The geo replication locations.')
		@minLength(1)
		@validate(
			value =>
				Common.ContainsUniqueStrings(sys.map(
					value,
					item =>
						item.locationName
				)),
			'Location names must be unique within locations.'
		)
		locations: Location[]
		@description('Indicates what services are allowed to bypass firewall checks.')
		networkAclBypass: resourceInput<'Microsoft.DocumentDB/databaseAccounts@2026-07-15'>.properties.networkAclBypass
		@description('The resource IDs allowed to bypass the account firewall. An empty list grants no resource-specific exceptions.')
		networkAclBypassResourceIds: string[]
		@description('Specifies whether automatic failover is enabled for individual partitions. Enabling it incurs Business Critical pricing and prevents in-account restore.')
		perPartitionAutomaticFailoverEnabled: bool
		@description('The network access mode.')
		publicNetworkAccess: Common.DataPlanePublicNetworkAccess
		@description('The subnet access rules. An empty list allows no subnets through service endpoints.')
		@maxLength(256)
		virtualNetworkRules: VirtualNetworkRule[]
	}
	@description('The tags.')
	tags: Common.Tags
}

/* RESOURCES */

resource DocumentDB_databaseAccounts_ 'Microsoft.DocumentDB/databaseAccounts@2026-07-15' = {
	#disable-next-line BCP036 // Cosmos DB's Bicep type omits the space in the combined managed identity type.
	identity: settings.identity
	kind: 'GlobalDocumentDB'
	location: settings.location
	name: settings.name
	properties: {
		backupPolicy: settings.properties.backupPolicy
		capacity: settings.properties.?capacity
		consistencyPolicy: settings.properties.consistencyPolicy
		createMode: 'Default'
		databaseAccountOfferType: 'Standard'
		disableLocalAuth: true
		enforceHierarchicalPartitionKeyIdLastLevel: settings.properties.enforceHierarchicalPartitionKeyIdLastLevel
		ipRules: settings.properties.?ipRules
		isVirtualNetworkFilterEnabled: settings.properties.isVirtualNetworkFilterEnabled
		locations: sys.map(
			settings.properties.locations,
			(
				item,
				index
			) => {
				failoverPriority: index
				isZoneRedundant: item.isZoneRedundant
				locationName: item.locationName
			}
		)
		minimalTlsVersion: 'Tls12'
		networkAclBypass: settings.properties.networkAclBypass
		networkAclBypassResourceIds: settings.properties.networkAclBypassResourceIds
		perPartitionAutomaticFailoverEnabled: settings.properties.perPartitionAutomaticFailoverEnabled
		publicNetworkAccess: settings.properties.publicNetworkAccess
		virtualNetworkRules: settings.properties.virtualNetworkRules
	}
	tags: settings.tags
}

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		DocumentDB_databaseAccounts_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: DocumentDB_databaseAccounts_
	}
]

#disable-next-line use-recent-api-versions // The preview version is required for logAnalyticsDestinationType.
resource Insights_diagnosticSettings_ 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = [
	for item in extensions.Insights.diagnosticSettings: {
		name: item.name
		properties: item.properties
		scope: DocumentDB_databaseAccounts_
	}
]
