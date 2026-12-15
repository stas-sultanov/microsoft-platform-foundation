metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.Sql/servers/databases resource for a new standalone database with provisioned compute.

Decisions:
- The parent server must use platform-managed transparent data encryption keys.
- Transparent data encryption is enabled for the database.
- Database-level auditing uses Azure Monitor and requires a diagnostic setting that enables SQLSecurityAuditEvents.
- Serverless compute and elastic pools are not supported.
'''
metadata kind = 'ResourceSpec'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../../Authorization/roleAssignments/library.bicep'

import * as Common from '../../../library.bicep'

import * as InsightsDiagnosticSettings from '../../../Insights/diagnosticSettings/library.bicep'

/* TYPES */

@description('The database auditing settings resource.')
@sealed()
type AuditingSettingsResource = {
	@description('The name.')
	name: 'default'
	@description('The configurable properties.')
	@sealed()
	properties: {
		@description('The audit actions and groups.')
		auditActionsAndGroups: string[]?
		@description('The maximum delay in milliseconds before audit actions are processed.')
		@maxValue(2147483647)
		@minValue(1000)
		queueDelayMs: int
		@description('The state of the audit.')
		state: Common.DisabledEnabledState
	}
}

@description('The managed identity configuration supported by the database.')
@discriminator('type')
type DatabaseIdentity =
	| Common.IdentityNone
	| Common.IdentityUserAssigned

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

@description('The name of the parent Microsoft.Sql/servers resource.')
@maxLength(63)
@minLength(1)
param parentName string

@description('The child resources.')
@sealed()
@validate(
	value =>
		value.?auditingSettings == null || sys.empty(value.auditingSettings!) || value.auditingSettings![0].properties.state != 'Enabled' || !sys.empty(sys.filter(
			extensions.Insights.diagnosticSettings,
			setting =>
				!sys.empty(sys.filter(
					setting.properties.?logs ?? [],
					log =>
						log.?category == 'SQLSecurityAuditEvents' && log.enabled
				))
		)),
	'When auditingSettings state is "Enabled", extensions.Insights.diagnosticSettings must enable the "SQLSecurityAuditEvents" category.'
)
param resources {
	auditingSettings: [
		AuditingSettingsResource
	]?
}

@description('The resource settings.')
@sealed()
param settings {
	@description('The identity.')
	identity: DatabaseIdentity
	@description('The geo-location.')
	location: string
	@description('The name.')
	@maxLength(128)
	@minLength(1)
	name: string
	@description('The configurable properties.')
	@sealed()
	properties: {
		@description('The collation of the database.')
		collation: string?
		@description('The ID of the Microsoft.Maintenance/maintenanceConfigurations resource.')
		maintenanceConfigurationId: string
		@description('The maximum database size in bytes.')
		maxSizeBytes: int?
		@description('The storage redundancy for database backups.')
		requestedBackupStorageRedundancy: (
			| 'Geo'
			| 'GeoZone'
			| 'Local'
			| 'Zone')
		@description('Specifies whether the database is zone redundant.\r\nAvailable only when the SKU is General Purpose, Business Critical, or Hyperscale in the vCore-based model, or Premium in the DTU-based model, and the region supports availability zones.')
		zoneRedundant: bool
	}
	@description('The SKU.')
	@validate(
		value =>
			!sys.startsWith(
				sys.toLower(value.name),
				'gp_s_'
			) && !sys.startsWith(
				sys.toLower(value.name),
				'hs_s_'
			),
		'sku.name must not specify a serverless SKU.'
	)
	sku: resourceInput<'Microsoft.Sql/servers/databases@2025-01-01'>.sku
	@description('The tags.')
	tags: Common.Tags
}

/* EXISTING RESOURCES */

resource Sql_servers_ 'Microsoft.Sql/servers@2025-01-01' existing = {
	name: parentName
}

/* RESOURCES */

resource Sql_servers_databases_ 'Microsoft.Sql/servers/databases@2025-01-01' = {
	identity: settings.identity
	location: settings.location
	name: settings.name
	parent: Sql_servers_
	properties: {
		collation: settings.properties.?collation
		createMode: 'Default'
		maintenanceConfigurationId: settings.properties.maintenanceConfigurationId
		maxSizeBytes: settings.properties.?maxSizeBytes
		requestedBackupStorageRedundancy: settings.properties.requestedBackupStorageRedundancy
		zoneRedundant: settings.properties.zoneRedundant
	}
	sku: settings.sku
	tags: settings.tags
}

resource Sql_servers_databases_auditingSettings__Default 'Microsoft.Sql/servers/databases/auditingSettings@2025-01-01' = if (resources.?auditingSettings != null && length(resources.auditingSettings!) > 0) {
	name: resources.auditingSettings![0].name
	parent: Sql_servers_databases_
	properties: {
		...resources.auditingSettings![0].properties
		isAzureMonitorTargetEnabled: true
	}
}

resource Sql_servers_databases_transparentDataEncryption__Current 'Microsoft.Sql/servers/databases/transparentDataEncryption@2025-01-01' = {
	name: 'current'
	parent: Sql_servers_databases_
	properties: {
		state: 'Enabled'
	}
}

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		Sql_servers_databases_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: Sql_servers_databases_
	}
]

#disable-next-line use-recent-api-versions // The preview version is required for logAnalyticsDestinationType.
resource Insights_diagnosticSettings_ 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = [
	for item in extensions.Insights.diagnosticSettings: {
		name: item.name
		properties: item.properties
		scope: Sql_servers_databases_
	}
]
