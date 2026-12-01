metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.DocumentDB/databaseAccounts resource for a provisioned throughput DocumentDB account.

Decisions:
- Default Provision.
- Provisioned throughput.
- GlobalDocumentDB account kind.
'''

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../../library/Authorization/roleAssignments.bicep'

import * as Common from '../../../library/common.bicep'

import * as InsightsDiagnosticSettings from '../../../library/Insights/diagnosticSettings.bicep'

/* TYPES */

@description('A geo-replication location.')
@sealed()
type Location = {
	@description('Specifies whether zone redundancy is enabled for this region.')
	isZoneRedundant: bool
	@description('The region name.')
	locationName: string
}

/* TYPES - Consistency */

@description('The bounded staleness consistency policy.')
@sealed()
type BoundedStalenessConsistency = {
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
type ConsistentPrefixConsistency = {
	@description('The level.')
	defaultConsistencyLevel: 'ConsistentPrefix'
}

@description('The eventual consistency policy.')
@sealed()
type EventualConsistency = {
	@description('The level.')
	defaultConsistencyLevel: 'Eventual'
}

@description('The session consistency policy.')
@sealed()
type SessionConsistency = {
	@description('The level.')
	defaultConsistencyLevel: 'Session'
}

@description('The strong consistency policy.')
@sealed()
type StrongConsistency = {
	@description('The level.')
	defaultConsistencyLevel: 'Strong'
}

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
	name: resourceInput<'Microsoft.DocumentDB/databaseAccounts@2025-11-01-preview'>.name
	@description('The configurable properties.')
	@sealed()
	@validate(
		value =>
			(value.consistencyPolicy.defaultConsistencyLevel == 'BoundedStaleness' && sys.length(value.locations) > 1
				? value.consistencyPolicy.maxIntervalInSeconds >= 300 && value.consistencyPolicy.maxStalenessPrefix >= 100000
				: true),
		'When defaultConsistencyLevel is "BoundedStaleness" and locations contains multiple locations, maxIntervalInSeconds must be at least 300 and maxStalenessPrefix must be at least 100000.'
	)
	properties: {
		@description('The policy for taking backups on an account.')
		backupPolicy: resourceInput<'Microsoft.DocumentDB/databaseAccounts@2025-11-01-preview'>.properties.backupPolicy
		@description('Properties related to capacity enforcement on an account.')
		capacity: resourceInput<'Microsoft.DocumentDB/databaseAccounts@2025-11-01-preview'>.properties.capacity?
		@description('The consistency policy.')
		@discriminator('defaultConsistencyLevel')
		consistencyPolicy:
			| BoundedStalenessConsistency
			| ConsistentPrefixConsistency
			| EventualConsistency
			| SessionConsistency
			| StrongConsistency
		@description('List of IpRules.')
		ipRules: resourceInput<'Microsoft.DocumentDB/databaseAccounts@2025-11-01-preview'>.properties.ipRules?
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
		networkAclBypass: resourceInput<'Microsoft.DocumentDB/databaseAccounts@2025-11-01-preview'>.properties.networkAclBypass
		@description('The network access mode.')
		publicNetworkAccess:
			| 'Disabled'
			| 'Enabled'
			| 'SecuredByPerimeter'
	}
	@description('The tags.')
	tags: resourceInput<'Microsoft.DocumentDB/databaseAccounts@2025-11-01-preview'>.tags
}

/* RESOURCES */

#disable-next-line use-recent-api-versions // The preview version is required for capacityMode; the 2026-04-01-preview Bicep types incorrectly mark locations and databaseAccountOfferType as read-only.
resource DocumentDB_databaseAccounts_ 'Microsoft.DocumentDB/databaseAccounts@2025-11-01-preview' = {
	#disable-next-line BCP036 // Cosmos DB's Bicep type omits the space in the combined managed identity type.
	identity: settings.identity
	kind: 'GlobalDocumentDB'
	location: settings.location
	name: settings.name
	properties: {
		backupPolicy: settings.properties.backupPolicy
		capacity: settings.properties.?capacity
		capacityMode: 'Provisioned'
		consistencyPolicy: settings.properties.consistencyPolicy
		createMode: 'Default'
		databaseAccountOfferType: 'Standard'
		disableLocalAuth: true
		ipRules: settings.properties.?ipRules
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
		publicNetworkAccess: settings.properties.publicNetworkAccess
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
