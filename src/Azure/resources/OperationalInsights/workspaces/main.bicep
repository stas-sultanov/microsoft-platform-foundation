metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.OperationalInsights/workspaces resource.

Decisions:
- Allow log access through permissions on the monitored resource.
- Support pay-as-you-go ingestion or a capacity reservation with an explicit daily commitment.
- Require an explicit retention period and allow immediate purge only for 30-day retention.
- Allow a daily ingestion cap in whole gigabytes or an explicit unlimited quota.
- Allow an existing data collection rule to serve as the workspace default.
- Exclude combined system-assigned and user-assigned identities.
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

@description('The workspace pricing configuration.')
@discriminator('name')
type Sku =
	| SkuCapacityReservation
	| SkuPerGB2018

@description('The Commitment Tier pricing configuration.')
@sealed()
type SkuCapacityReservation = {
	@description('The capacity reservation level in GB per day.\r\nAvailable only when sku.name is "CapacityReservation".')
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
type SkuPerGB2018 = {
	@description('The name.')
	name: 'PerGB2018'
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
		dataCollectionRuleAssociations: InsightsDataCollectionRuleAssociations.Resource[]
		diagnosticSettings: InsightsDiagnosticSettings.Resource[]
	}
}

@description('The resource settings.')
@sealed()
param settings {
	@description('The identity.')
	@discriminator('type')
	identity:
		| Common.IdentityNone
		| Common.IdentitySystemAssigned
		| Common.IdentityUserAssigned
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
			value.retentionInDays == 30 || value.features.?immediatePurgeDataOn30Days == null,
		'When retentionInDays is not 30, features.immediatePurgeDataOn30Days must not be specified.'
	)
	properties: {
		@description('The ID of the Microsoft.Insights/dataCollectionRules resource.')
		defaultDataCollectionRuleResourceId: string?
		@description('The features of the workspace.')
		@sealed()
		features: {
			@description('Specifies whether data is purged immediately after 30 days.\r\nAvailable only when retentionInDays is 30.')
			immediatePurgeDataOn30Days: bool?
		}
		@description('The network access type for ingestion.')
		publicNetworkAccessForIngestion: Common.DataPlanePublicNetworkAccess
		@description('The network access type for query.')
		publicNetworkAccessForQuery: Common.DataPlanePublicNetworkAccess
		@description('The data retention in days.')
		@minValue(30)
		@maxValue(730)
		retentionInDays: int
		@description('The SKU.')
		sku: Sku
		@description('The daily volume cap for ingestion.')
		@sealed()
		workspaceCapping: {
			@description('The daily ingestion quota in GB. A value of -1 disables the quota.')
			@validate(
				value =>
					value == -1 || value > 0,
				'dailyQuotaGb must be -1 or a positive integer.'
			)
			dailyQuotaGb: int
		}?
	}
	@description('The tags.')
	tags: Common.Tags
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

resource Insights_dataCollectionRuleAssociations_ 'Microsoft.Insights/dataCollectionRuleAssociations@2024-03-11' = [
	for item in extensions.Insights.dataCollectionRuleAssociations: {
		name: item.name
		properties: item.properties
		scope: OperationalInsights_workspaces_
	}
]

#disable-next-line use-recent-api-versions // The preview version is required for logAnalyticsDestinationType.
resource Insights_diagnosticSettings_ 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = [
	for item in extensions.Insights.diagnosticSettings: {
		name: item.name
		properties: item.properties
		scope: OperationalInsights_workspaces_
	}
]
