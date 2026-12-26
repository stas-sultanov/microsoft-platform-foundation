metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.Cache/redisEnterprise/databases resource.

Decisions:
- Require encrypted client connections.
- Require explicit clustering and eviction policies.
- Require an explicit Redis upgrade deferral setting.
- Accept a single persistence mode with a matching frequency.
- Leave persistence disabled unless configured.
- Allow active geo-replication across linked databases.
- Allow Redis modules with optional arguments.
- Allow custom keyspace notifications.
- Allow a custom client port.
'''
metadata kind = 'Resource'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as InsightsDiagnosticSettings from '../../../Insights/diagnosticSettings/library.bicep'

/* TYPES */

@description('A linked Redis Enterprise database.')
@sealed()
type LinkedDatabase = {
	@description('The ID of the Microsoft.Cache/redisEnterprise/databases resource.')
	id: string
}

@description('The persistence configuration.')
@discriminator('type')
type Persistence =
	| PersistenceAOF
	| PersistenceRDB

@description('AOF persistence settings.')
@sealed()
type PersistenceAOF = {
	@description('The type.')
	type: 'AOF'
	@description('The frequency.')
	frequency:
		| '1s'
}

@description('RDB persistence settings.')
@sealed()
type PersistenceRDB = {
	@description('The type.')
	type: 'RDB'
	@description('The frequency.')
	frequency:
		| '1h'
		| '6h'
		| '12h'
}

@description('A Redis module.')
@sealed()
type RedisModule = {
	@description('The module configuration arguments.')
	args: string?
	@description('The module name.')
	name:
		| 'RedisBloom'
		| 'RedisJSON'
		| 'RedisTimeSeries'
		| 'RediSearch'
}

/* PARAMETERS */

@description('The extensions settings.')
@sealed()
param extensions {
	@sealed()
	Insights: {
		diagnosticSettings: InsightsDiagnosticSettings.Resource[]
	}
}

@description('The name of the parent Microsoft.Cache/redisEnterprise resource.')
@maxLength(60)
@minLength(1)
param parentName string

@description('The resource settings.')
@sealed()
param settings {
	@description('The name.')
	name: 'default'
	@description('The configurable properties.')
	@sealed()
	@validate(
		value =>
			(value.?geoReplication == null || value.?persistence == null) && (value.?geoReplication == null || (!sys.contains(
				sys.map(
					value.?modules ?? [],
					item =>
						item.name
				),
				'RedisBloom'
			) && !sys.contains(
				sys.map(
					value.?modules ?? [],
					item =>
						item.name
				),
				'RedisTimeSeries'
			))) && (!sys.contains(
				sys.map(
					value.?modules ?? [],
					item =>
						item.name
				),
				'RediSearch'
			) || (value.clusteringPolicy != 'OSSCluster' && value.evictionPolicy == 'NoEviction')),
		'''
When geoReplication is specified, persistence must not be specified and modules must not include "RedisBloom" or "RedisTimeSeries".
When modules includes "RediSearch", clusteringPolicy must not be "OSSCluster" and evictionPolicy must be "NoEviction".
'''
	)
	properties: {
		@description('The clustering policy.\r\n"NoCluster" is available only for non-Flash Optimized SKUs with a cache size of at most 25 GB.')
		clusteringPolicy:
			| 'EnterpriseCluster'
			| 'NoCluster'
			| 'OSSCluster'
		@description('The Redis version upgrade deferral mode.')
		deferUpgrade:
			| 'Deferred'
			| 'NotDeferred'
		@description('The eviction policy.')
		evictionPolicy:
			| 'AllKeysLFU'
			| 'AllKeysLRU'
			| 'AllKeysRandom'
			| 'NoEviction'
			| 'VolatileLFU'
			| 'VolatileLRU'
			| 'VolatileRandom'
			| 'VolatileTTL'
		@description('The active geo-replication configuration.\r\nAvailable only when the parent SKU is not "Balanced_B0", "Balanced_B1", or a Flash Optimized SKU.')
		@sealed()
		geoReplication: {
			@description('The name of the linked database group.')
			groupNickname: string?
			@description('The linked databases.')
			linkedDatabases: LinkedDatabase[]?
		}?
		@description('The Redis modules. "RedisBloom", "RedisTimeSeries", and "RediSearch" are unavailable for the Flash Optimized SKU.')
		modules: RedisModule[]?
		@description('The keyspace notification event types.')
		@validate(
			value =>
				sys.empty(value ?? '') || sys.contains(
					value ?? '',
					'K'
				) || sys.contains(
					value ?? '',
					'E'
				),
			'When notifyKeyspaceEvents is not empty, notifyKeyspaceEvents must contain "K" or "E".'
		)
		notifyKeyspaceEvents: string?
		@description('The persistence configuration. When omitted, persistence is disabled.')
		persistence: Persistence?
		@description('The database endpoint port.')
		@maxValue(65535)
		@minValue(1)
		port: int?
	}
}

/* EXISTING RESOURCES */

resource Cache_redisEnterprise_ 'Microsoft.Cache/redisEnterprise@2026-09-01' existing = {
	name: parentName
}

/* RESOURCES */

resource Cache_redisEnterprise_databases_ 'Microsoft.Cache/redisEnterprise/databases@2026-09-01' = {
	name: settings.name
	parent: Cache_redisEnterprise_
	properties: {
		...settings.properties
		accessKeysAuthentication: 'Disabled'
		clientProtocol: 'Encrypted'
		persistence: settings.properties.?persistence == null
			? null
			: {
					aofEnabled: settings.properties.persistence!.?type == 'AOF'
					aofFrequency: settings.properties.persistence!.?type == 'AOF'
						? settings.properties.persistence!.frequency
						: null
					rdbEnabled: settings.properties.persistence!.?type == 'RDB'
					rdbFrequency: settings.properties.persistence!.?type == 'RDB'
						? settings.properties.persistence!.frequency
						: null
				}
	}
}

/* EXTENSIONS */

#disable-next-line use-recent-api-versions // The preview version is required for logAnalyticsDestinationType.
resource Insights_diagnosticSettings_ 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = [
	for item in extensions.Insights.diagnosticSettings: {
		name: item.name
		properties: item.properties
		scope: Cache_redisEnterprise_databases_
	}
]
