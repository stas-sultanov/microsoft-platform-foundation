metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = 'Provisions a Microsoft.Monitor/accounts resource with extensions.'
metadata kind = 'Resource'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../Authorization/roleAssignments/library.bicep'

import * as Common from '../../library.bicep'

import * as InsightsDiagnosticSettings from '../../Insights/diagnosticSettings/library.bicep'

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
param settings {
	@description('The identity.')
	identity: resourceInput<'Microsoft.Monitor/accounts@2025-10-03'>.identity
	@description('The geo-location.')
	location: string
	@description('The name.')
	name: string
	@description('The configurable properties.')
	@sealed()
	properties: {
		@description('The public network access setting.')
		publicNetworkAccess: Common.DataPlanePublicNetworkAccessWithoutPerimeter
	}
	@description('The tags.')
	tags: resourceInput<'Microsoft.Monitor/accounts@2025-10-03'>.tags
}

/* RESOURCES */

resource Monitor_accounts_ 'Microsoft.Monitor/accounts@2025-10-03' = {
	identity: settings.identity
	location: settings.location
	name: settings.name
	properties: {
		metrics: {
			enableAccessUsingResourcePermissions: true
		}
		publicNetworkAccess: settings.properties.publicNetworkAccess
	}
	tags: settings.tags
}

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		Monitor_accounts_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: Monitor_accounts_
	}
]

#disable-next-line use-recent-api-versions // The preview version is required for consistency with other diagnostic settings using logAnalyticsDestinationType.
resource Insights_diagnosticSettings_ 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = [
	for item in extensions.Insights.diagnosticSettings: {
		name: item.name
		properties: item.properties
		scope: Monitor_accounts_
	}
]
