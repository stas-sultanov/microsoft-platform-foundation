metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = 'Provisions a Microsoft.Sql/servers resource with extensions.'
metadata kind = 'Resource'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../Authorization/roleAssignments/library.bicep'

import * as InsightsDiagnosticSettings from '../../Insights/diagnosticSettings/library.bicep'

/* TYPES */

@description('Represents a firewall rule resource.')
@sealed()
type FirewallRuleResource = {
	@description('The name.')
	name: string
	@description('The start IP address of the firewall rule.')
	properties: resourceInput<'Microsoft.Sql/servers/firewallRules@2025-01-01'>.properties
}

/* PARAMETERS */

@description('The extension settings.')
@sealed()
param extensions {
	@sealed()
	Authorization: {
		roleAssignments: AuthorizationRoleAssignments.ResourceInput[]
	}?
}

@description('The child resources.')
@sealed()
@validate(
	value => settings.properties.publicNetworkAccess != 'Disabled' || sys.empty(value.?firewallRules ?? []),
	'When settings.properties.publicNetworkAccess is "Disabled", firewallRules must be empty.'
)
param resources {
	auditingSettings: [
		@sealed()
		{
			@description('The name.')
			name: 'default'
			@description('The configurable properties.')
			@sealed()
			properties: {
				@description('The audit actions and groups.')
				auditActionsAndGroups: resourceInput<'Microsoft.Sql/servers/auditingSettings@2025-01-01'>.properties.auditActionsAndGroups?
				@description('Specifies whether audit events are sent to Azure Monitor.')
				isAzureMonitorTargetEnabled: true
				@maxValue(2147483647)
				@minValue(1000)
				queueDelayMs: int
				@description('Specifies the state of the audit.')
				state: resourceInput<'Microsoft.Sql/servers/auditingSettings@2025-01-01'>.properties.state
			}
		}
	]?
	connectionPolicies: [
		@sealed()
		{
			@description('The name.')
			name: 'default'
			@description('The configurable properties.')
			properties: resourceInput<'Microsoft.Sql/servers/connectionPolicies@2025-01-01'>.properties
		}
	]
	databases: [
		@sealed()
		{
			@description('The extension settings.')
			@sealed()
			extensions: {
				@sealed()
				Insights: {
					diagnosticSettings: InsightsDiagnosticSettings.Resource[]
				}
			}
			@description('The name.')
			name: 'master'
		}
	]
	firewallRules: FirewallRuleResource[]?
}

@description('The resource settings.')
@sealed()
param settings {
	@description('The identity.')
	identity: resourceInput<'Microsoft.Sql/servers@2025-01-01'>.identity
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
			principalType: resourceInput<'Microsoft.Sql/servers@2025-01-01'>.properties.administrators.principalType
			@description('The id of the Entra tenant.')
			tenantId: string?
		}
		@description('Specifies whether IPv6 is enabled for this server.')
		isIPv6Enabled: resourceInput<'Microsoft.Sql/servers@2025-01-01'>.properties.isIPv6Enabled
		@description('The network access mode.')
		publicNetworkAccess: resourceInput<'Microsoft.Sql/servers@2025-01-01'>.properties.publicNetworkAccess
		@description('The ID of the Microsoft.ManagedIdentity/userAssignedIdentities resource.')
		primaryUserAssignedIdentityId: resourceInput<'Microsoft.Sql/servers@2025-01-01'>.properties.primaryUserAssignedIdentityId
		@description('Specifies whether outbound network access is restricted for this server.')
		restrictOutboundNetworkAccess: resourceInput<'Microsoft.Sql/servers@2025-01-01'>.properties.restrictOutboundNetworkAccess
		@description('The number of days this server will stay soft-deleted.')
		retentionDays: resourceInput<'Microsoft.Sql/servers@2025-01-01'>.properties.retentionDays
	}
	@description('The tags.')
	tags: resourceInput<'Microsoft.Sql/servers@2025-01-01'>.tags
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

resource Sql_servers_auditingSettings__Default 'Microsoft.Sql/servers/auditingSettings@2025-01-01' = if (resources.?auditingSettings != null && length(resources.auditingSettings!) > 0) {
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

#disable-next-line use-recent-api-versions // The preview version is required for logAnalyticsDestinationType.
resource Insights_diagnosticSettings__Master 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = [
	for item in resources.databases[0].extensions.Insights.diagnosticSettings: {
		name: item.name
		properties: item.properties
		scope: Sql_servers_databases__Master
	}
]
