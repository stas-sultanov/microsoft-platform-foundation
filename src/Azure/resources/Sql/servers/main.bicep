metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.Sql/servers resource.

Decisions:
- Default the Microsoft Entra administrator's tenant to the deployment tenant.
- Require a primary user-assigned identity ID.
- Require an explicit soft-delete retention period.
- Configure exactly one server connection policy.
- Manage only the master database with the server.
- Reject firewall rules when public network access is disabled.
- Send optional server audit events to Azure Monitor.
- Require master database diagnostics to export "SQLSecurityAuditEvents" when server auditing is enabled.
'''
metadata kind = 'Resource'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../Authorization/roleAssignments/library.bicep'

import * as Common from '../../library.bicep'

import * as InsightsDataCollectionRuleAssociations from '../../Insights/dataCollectionRuleAssociations/library.bicep'

import * as InsightsDiagnosticSettings from '../../Insights/diagnosticSettings/library.bicep'

/* TYPES */

@description('The configuration of a Microsoft.Sql/servers/auditingSettings resource.')
@sealed()
type AuditingSettingsResource = {
	@description('The name.')
	name: 'default'
	@description('The configurable properties.')
	@sealed()
	properties: {
		@description('The audit actions and groups.')
		auditActionsAndGroups: string[]?
		@description('Specifies whether audit events are sent to Azure Monitor.')
		isAzureMonitorTargetEnabled: true
		@description('The maximum delay in milliseconds before audit actions are processed.')
		@maxValue(2147483647)
		@minValue(1000)
		queueDelayMs: int
		@description('The state of the audit.')
		state: Common.DisabledEnabledState
	}
}

@description('The configuration of a Microsoft.Sql/servers/connectionPolicies resource.')
@sealed()
type ConnectionPolicyResource = {
	@description('The name.')
	name: 'default'
	@description('The configurable properties.')
	@sealed()
	properties: {
		@description('The connection type.')
		connectionType:
			| 'Default'
			| 'Proxy'
			| 'Redirect'
	}
}

@description('The configuration of a Microsoft.Sql/servers/firewallRules resource.')
@sealed()
type FirewallRuleResource = {
	@description('The name.')
	@maxLength(128)
	@minLength(1)
	name: string
	@description('The start and end IP addresses of the firewall rule.')
	properties: resourceInput<'Microsoft.Sql/servers/firewallRules@2025-01-01'>.properties
}

@description('The master database and its diagnostic settings.')
@sealed()
type MasterDatabaseResourceInput = {
	@description('The extension settings.')
	@sealed()
	extensions: {
		@description('The Azure Monitor extensions.')
		@sealed()
		Insights: {
			@description('The diagnostic settings for the master database.')
			diagnosticSettings: InsightsDiagnosticSettings.Resource[]
		}
	}
	@description('The name.')
	name: 'master'
}

/* PARAMETERS */

@description('The extension settings.')
@sealed()
param extensions {
	@sealed()
	Authorization: {
		roleAssignments: AuthorizationRoleAssignments.ResourceInput[]
	}?
	@sealed()
	Insights: {
		dataCollectionRuleAssociations: InsightsDataCollectionRuleAssociations.Resource[]
	}
}

@description('The child resources.')
@sealed()
@validate(
	value =>
		(settings.properties.publicNetworkAccess != 'Disabled' || sys.empty(value.?firewallRules ?? [])) && (value.?auditingSettings == null || sys.empty(value.auditingSettings!) || value.auditingSettings![0].properties.state != 'Enabled' || !sys.empty(sys.filter(
			value.databases[0].extensions.Insights.diagnosticSettings,
			setting =>
				!sys.empty(sys.filter(
					setting.properties.?logs ?? [],
					log =>
						log.?category == 'SQLSecurityAuditEvents' && log.enabled
				))
		))),
	'When settings.properties.publicNetworkAccess is "Disabled", firewallRules must be empty.\nWhen auditingSettings state is "Enabled", databases[0].extensions.Insights.diagnosticSettings must enable the "SQLSecurityAuditEvents" category.'
)
param resources {
	auditingSettings: [
		AuditingSettingsResource
	]?
	connectionPolicies: [
		ConnectionPolicyResource
	]
	databases: [
		MasterDatabaseResourceInput
	]
	firewallRules: FirewallRuleResource[]?
}

@description('The resource settings.')
@sealed()
param settings {
	@description('The identity.')
	identity: Common.Identity
	@description('The geo-location.')
	location: string
	@description('The name.')
	@minLength(1)
	@maxLength(63)
	name: string
	@description('The configurable properties.')
	@sealed()
	properties: {
		@description('The server Entra ID administrator.')
		@sealed()
		administrators: {
			@description('Name of the principal within the Entra tenant.')
			name: string
			@description('ObjectId of the principal within the Entra tenant.')
			objectId: string
			@description('Type of the principal within the Entra tenant.')
			principalType:
				| 'Application'
				| 'Group'
				| 'User'
			@description('The id of the Entra tenant.')
			tenantId: string?
		}
		@description('The IPv6 support mode.')
		isIPv6Enabled: Common.DisabledEnabledState
		@description('The network access mode.')
		publicNetworkAccess: Common.DataPlanePublicNetworkAccess
		@description('The ID of the Microsoft.ManagedIdentity/userAssignedIdentities resource.')
		primaryUserAssignedIdentityId: string
		@description('Specifies whether outbound network access is restricted for this server.')
		restrictOutboundNetworkAccess:
			| Common.DisabledEnabledState
			| 'SecuredByPerimeter'
		@description('The number of days this server will stay soft-deleted.')
		retentionDays: int
	}
	@description('The tags.')
	tags: Common.Tags
}

/* RESOURCES */

resource Sql_servers_ 'Microsoft.Sql/servers@2025-01-01' = {
	identity: settings.identity
	location: settings.location
	name: settings.name
	properties: {
		administrators: {
			administratorType: 'ActiveDirectory'
			azureADOnlyAuthentication: true
			login: settings.properties.administrators.name
			principalType: settings.properties.administrators.principalType
			sid: settings.properties.administrators.objectId
			tenantId: settings.properties.administrators.?tenantId ?? az.tenant().tenantId
		}
		isIPv6Enabled: settings.properties.isIPv6Enabled
		minimalTlsVersion: '1.3'
		primaryUserAssignedIdentityId: settings.properties.primaryUserAssignedIdentityId
		publicNetworkAccess: settings.properties.publicNetworkAccess
		restrictOutboundNetworkAccess: settings.properties.restrictOutboundNetworkAccess
		retentionDays: settings.properties.retentionDays
	}
	tags: settings.tags
}

resource Sql_servers_auditingSettings__Default 'Microsoft.Sql/servers/auditingSettings@2025-01-01' = if (resources.?auditingSettings != null && sys.length(resources.auditingSettings!) > 0) {
	name: resources.auditingSettings![0].name
	parent: Sql_servers_
	properties: resources.auditingSettings![0].properties
}

resource Sql_servers_connectionPolicies__Default 'Microsoft.Sql/servers/connectionPolicies@2025-01-01' = {
	name: resources.connectionPolicies[0].name
	parent: Sql_servers_
	properties: resources.connectionPolicies[0].properties
}

resource Sql_servers_databases__Master 'Microsoft.Sql/servers/databases@2025-01-01' = {
	location: settings.location
	name: resources.databases[0].name
	parent: Sql_servers_
	properties: {}
}

resource Sql_servers_firewallRules_ 'Microsoft.Sql/servers/firewallRules@2025-01-01' = [
	for item in resources.?firewallRules ?? []: {
		name: item.name
		parent: Sql_servers_
		properties: item.properties
	}
]

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		Sql_servers_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: Sql_servers_
	}
]

resource Insights_dataCollectionRuleAssociations_ 'Microsoft.Insights/dataCollectionRuleAssociations@2024-03-11' = [
	for item in extensions.Insights.dataCollectionRuleAssociations: {
		name: item.name
		properties: item.properties
		scope: Sql_servers_
	}
]

#disable-next-line use-recent-api-versions // The preview version is required for logAnalyticsDestinationType.
resource Insights_diagnosticSettings__Master 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = [
	for item in resources.databases[0].extensions.Insights.diagnosticSettings: {
		name: item.name
		properties: item.properties
		scope: Sql_servers_databases__Master
	}
]
