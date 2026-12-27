metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.Insights/dataCollectionRules resource for log-based monitoring of Linux VMs.

Decisions:
- Collect only the VM Insights DetailedMetrics performance counters every 60 seconds.
- Route the Microsoft-InsightsMetrics stream to one Log Analytics workspace.
- Retry deployment on "InvalidOutputTable" or "InvalidPayload".
'''
metadata kind = 'ResourceSpec'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../Authorization/roleAssignments/library.bicep'

import * as Common from '../../library.bicep'

import * as InsightsDataCollectionRules from 'library.bicep'

import * as InsightsDiagnosticSettings from '../diagnosticSettings/library.bicep'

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
	identity: Common.Identity
	@description('The geo-location.')
	location: string
	@description('The name.')
	@minLength(1)
	name: string
	@description('The configurable properties.')
	@sealed()
	properties: {
		@description('The specification of destinations.')
		@sealed()
		destinations: {
			@description('Log Analytics destinations.')
			logAnalytics: [
				InsightsDataCollectionRules.LogAnalyticsDestination
			]
		}
	}
	@description('The tags.')
	tags: Common.Tags
}

/* RESOURCES */

// The output table may not be ready when this rule is deployed.
@retryOn([
	'InvalidOutputTable'
	'InvalidPayload'
])
resource Insights_dataCollectionRules_ 'Microsoft.Insights/dataCollectionRules@2024-03-11' = {
	identity: settings.identity
	kind: 'Linux'
	location: settings.location
	name: settings.name
	properties: {
		dataFlows: [
			{
				destinations: [
					'Default'
				]
				streams: [
					'Microsoft-InsightsMetrics'
				]
			}
		]
		dataSources: {
			performanceCounters: [
				{
					counterSpecifiers: [
						'\\VmInsights\\DetailedMetrics'
					]
					name: 'VMInsightsPerfCounters'
					samplingFrequencyInSeconds: 60 // for this type 60 is the only option allowed
					streams: [
						'Microsoft-InsightsMetrics'
					]
				}
			]
		}
		description: 'Data collection rule for Linux virtual machine log-based Insights.'
		destinations: {
			logAnalytics: [
				{
					...settings.properties.destinations.logAnalytics[0]
					name: 'Default'
				}
			]
		}
	}
	tags: settings.tags
}

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		Insights_dataCollectionRules_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: Insights_dataCollectionRules_
	}
]

#disable-next-line use-recent-api-versions // The preview version is required for logAnalyticsDestinationType.
resource Insights_diagnosticSettings_ 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = [
	for item in extensions.Insights.diagnosticSettings: {
		name: item.name
		properties: item.properties
		scope: Insights_dataCollectionRules_
	}
]
