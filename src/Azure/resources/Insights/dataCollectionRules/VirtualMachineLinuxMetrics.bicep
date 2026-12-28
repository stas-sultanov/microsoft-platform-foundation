metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.Insights/dataCollectionRules resource for OpenTelemetry monitoring of Linux VMs.

Decisions:
- Sample system metrics every 60 seconds.
- Collect CPU time, memory usage, filesystem usage, and uptime.
- Collect disk I/O volume, operation count, and operation time.
- Collect network I/O volume, dropped packets, and errors.
- Route the Microsoft-OtelPerfMetrics stream to one Azure Monitor workspace.
'''
metadata kind = 'ResourceSpec'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../Authorization/roleAssignments/library.bicep'

import * as Common from '../../library.bicep'

import * as InsightsDiagnosticSettings from '../diagnosticSettings/library.bicep'

/* TYPES */

@description('An Azure Monitor workspace destination.')
@sealed()
type MonitoringAccountDestination = {
	@description('The ID of the Microsoft.Monitor/accounts resource.')
	accountResourceId: string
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
			@description('Azure Monitor workspace destinations.')
			monitoringAccounts: [
				MonitoringAccountDestination
			]
		}
	}
	@description('The tags.')
	tags: Common.Tags
}

/* RESOURCES */

resource Insights_dataCollectionRules_ 'Microsoft.Insights/dataCollectionRules@2024-03-11' = {
	identity: settings.identity
	location: settings.location
	name: settings.name
	properties: {
		dataFlows: [
			{
				destinations: [
					'Default'
				]
				streams: [
					'Microsoft-OtelPerfMetrics'
				]
			}
		]
		dataSources: {
			performanceCountersOTel: [
				{
					counterSpecifiers: [
						'system.cpu.time'
						'system.memory.usage'
						'system.disk.io'
						'system.disk.operations'
						'system.disk.operation_time'
						'system.filesystem.usage'
						'system.network.io'
						'system.network.dropped'
						'system.network.errors'
						'system.uptime'
					]
					name: 'vmOtelSystemMetrics'
					samplingFrequencyInSeconds: 60
					streams: [
						'Microsoft-OtelPerfMetrics'
					]
				}
			]
		}
		description: 'Data collection rule for Linux virtual machine OpenTelemetry metrics-based Insights.'
		destinations: {
			monitoringAccounts: [
				{
					...settings.properties.destinations.monitoringAccounts[0]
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
