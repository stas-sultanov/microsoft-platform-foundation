metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = 'Provisions a Microsoft.OperationalInsights/workspaces resource with extensions.'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../../library/Authorization/roleAssignments.bicep'

import * as Common from '../../../library/common.bicep'

import * as InsightsDiagnosticSettings from '../../../library/Insights/diagnosticSettings.bicep'

/* TYPES */

@description('The Commitment Tier pricing configuration.')
@sealed()
type CapacityReservationSku = {
	@description('The capacity reservation level in GB per day.')
	capacityReservationLevel:
		| 100
		| 200
		| 300
		| 400
		| 500
		| 1000
		| 2000
		| 5000
		| 10000
		| 25000
		| 50000
	@description('The name.')
	name: 'CapacityReservation'
}

@description('The Pay-as-you-go pricing configuration.')
@sealed()
type PerGbSku = {
	@description('The name.')
	name: 'PerGB2018'
}

@description('The network access type for the workspace.')
type PublicNetworkAccess =
	| 'Disabled'
	| 'Enabled'
	| 'SecuredByPerimeter'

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
	@discriminator('type')
	identity:
		| Common.NoneIdentity
		| Common.SystemAssignedIdentity
		| Common.UserAssignedIdentity
	@description('The geo-location.')
	location: string
	@description('The name.')
	@minLength(4)
	@maxLength(63)
	name: string
	@description('The configurable properties.')
	@sealed()
	@validate(
		value =>
			value.features.?immediatePurgeDataOn30Days != true || value.retentionInDays == 30,
		'When features.immediatePurgeDataOn30Days is true, retentionInDays must be 30.'
	)
	properties: {
		@description('The ID of the Microsoft.Insights/dataCollectionRules resource.')
		defaultDataCollectionRuleResourceId: string?
		@description('The features of the workspace.')
		@sealed()
		features: {
			@description('Specifies whether data is purged immediately after 30 days. Requires: retentionInDays == 30.')
			immediatePurgeDataOn30Days: bool?
		}
		@description('The network access type for ingestion.')
		publicNetworkAccessForIngestion: PublicNetworkAccess
		@description('The network access type for query.')
		publicNetworkAccessForQuery: PublicNetworkAccess
		@description('The data retention in days.')
		@minValue(30)
		@maxValue(730)
		retentionInDays: int
		@description('The SKU.')
		@discriminator('name')
		sku:
			| CapacityReservationSku
			| PerGbSku
		@description('The daily volume cap for ingestion.')
		@sealed()
		workspaceCapping: {
			@description('The daily ingestion quota in GB.')
			dailyQuotaGb: int
		}?
	}
	@description('The tags.')
	tags: resourceInput<'Microsoft.OperationalInsights/workspaces@2026-03-01'>.tags
}

/* RESOURCES */

resource OperationalInsights_workspaces_ 'Microsoft.OperationalInsights/workspaces@2026-03-01' = {
	identity: settings.identity
	location: settings.location
	name: settings.name
	properties: {
		...settings.properties
		features: {
			disableLocalAuth: true
			enableLogAccessUsingOnlyResourcePermissions: true
			immediatePurgeDataOn30Days: settings.properties.features.?immediatePurgeDataOn30Days
		}
	}
	tags: settings.tags
}

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		OperationalInsights_workspaces_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: OperationalInsights_workspaces_
	}
]

#disable-next-line use-recent-api-versions // logAnalyticsDestinationType is available only in the preview API.
resource Insights_diagnosticSettings_ 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = [
	for item in extensions.Insights.diagnosticSettings: {
		name: item.name
		properties: item.properties
		scope: OperationalInsights_workspaces_
	}
]
