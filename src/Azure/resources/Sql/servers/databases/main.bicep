metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = 'Provisions a Microsoft.Sql/servers/databases resource with extensions.'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../../../library/Authorization/roleAssignments.bicep'

import * as InsightsDiagnosticSettings from '../../../../library/Insights/diagnosticSettings.bicep'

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
param parentName resourceInput<'Microsoft.Sql/servers@2025-01-01'>.name

@description('The child resources.')
@sealed()
param resources {
	auditingSettings: [
		@sealed()
		{
			@description('The name.')
			name: 'default'
			@sealed()
			@description('The configurable properties.')
			properties: {
				@description('The audit actions and groups.')
				auditActionsAndGroups: resourceInput<'Microsoft.Sql/servers/databases/auditingSettings@2025-01-01'>.properties.auditActionsAndGroups?
				@description('Specifies whether audit events are sent to Azure Monitor.')
				isAzureMonitorTargetEnabled: true
				@description('The maximum delay in milliseconds before audit actions are processed.')
				@maxValue(2147483647)
				@minValue(1000)
				queueDelayMs: int
				@description('The state of the audit.')
				state: resourceInput<'Microsoft.Sql/servers/databases/auditingSettings@2025-01-01'>.properties.state
			}
		}
	]?
}

@description('The resource settings.')
@sealed()
param settings {
	@description('The identity.')
	identity: resourceInput<'Microsoft.Sql/servers/databases@2025-01-01'>.identity?
	@description('The geo-location.')
	location: string
	@description('The name.')
	name: resourceInput<'Microsoft.Sql/servers/databases@2025-01-01'>.name
	@description('The configurable properties.')
	properties: resourceInput<'Microsoft.Sql/servers/databases@2025-01-01'>.properties
	@description('The SKU.')
	sku: resourceInput<'Microsoft.Sql/servers/databases@2025-01-01'>.sku
	@description('The tags.')
	tags: resourceInput<'Microsoft.Sql/servers/databases@2025-01-01'>.tags
}

/* EXISTING RESOURCES */

resource Sql_servers_ 'Microsoft.Sql/servers@2025-01-01' existing = {
	name: parentName
}

/* RESOURCES */

resource Sql_servers_databases_ 'Microsoft.Sql/servers/databases@2025-01-01' = {
	identity: settings.?identity ?? {
		type: 'None'
	}
	location: settings.location
	name: settings.name
	parent: Sql_servers_
	properties: settings.properties
	sku: settings.sku
	tags: settings.tags
}

resource Sql_servers_databases_auditingSettings__Default 'Microsoft.Sql/servers/databases/auditingSettings@2025-01-01' = if (resources.?auditingSettings != null) {
	name: resources.auditingSettings![0].name
	parent: Sql_servers_databases_
	properties: resources.auditingSettings![0].properties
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

#disable-next-line use-recent-api-versions // to use new features, preview version is required
resource Insights_diagnosticSettings_ 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = [
	for item in extensions.Insights.diagnosticSettings: {
		name: item.name
		properties: item.properties
		scope: Sql_servers_databases_
	}
]
