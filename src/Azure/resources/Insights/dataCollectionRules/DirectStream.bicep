metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.Insights/dataCollectionRules resource for direct log ingestion.

Decisions:
- Use a single input stream named "Custom-Direct".
- Require a nonempty schema with unique column names.
- Require one KQL transformation and an explicit output stream.
- Route the transformed stream to a single Log Analytics workspace.
- Allow a dedicated data collection endpoint.
- Retry deployment on "InvalidOutputTable".
'''
metadata kind = 'ResourceSpec'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../Authorization/roleAssignments/library.bicep'

import * as Common from '../../library.bicep'

import * as InsightsDataCollectionRules from 'library.bicep'

import * as InsightsDiagnosticSettings from '../diagnosticSettings/library.bicep'

/* TYPES */

@description('The transformation and output stream for the Custom-Direct input stream.')
@sealed()
type DirectStreamDataFlow = {
	@description('The output stream that identifies the destination table, for example "Custom-ApplicationLogs_CL".')
	outputStream: string
	@description('The KQL query used to transform stream data.')
	@minLength(1)
	@maxLength(15360)
	transformKql: string
}

@description('A column in the input stream.')
@sealed()
type StreamColumn = {
	@description('The name.')
	name: string
	@description('The data type.')
	type:
		| 'boolean'
		| 'datetime'
		| 'dynamic'
		| 'int'
		| 'long'
		| 'real'
		| 'string'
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
	@description('The geo-location.')
	location: string
	@description('The name.')
	@minLength(1)
	name: string
	@description('The configurable properties.')
	@sealed()
	properties: {
		@description('The ID of the Microsoft.Insights/dataCollectionEndpoints resource.')
		dataCollectionEndpointId: string?
		@description('Data flow configuration.')
		dataFlows: [
			DirectStreamDataFlow
		]
		@description('The data collection rule description.')
		description: string
		@description('Destination configuration.')
		@sealed()
		destinations: {
			@description('Log Analytics destinations.')
			logAnalytics: [
				InsightsDataCollectionRules.LogAnalyticsDestination
			]
		}
		@description('Custom stream declaration.')
		@sealed()
		streamDeclarations: {
			@sealed()
			'Custom-Direct': {
				@description('Columns in the stream declaration.')
				@minLength(1)
				@validate(
					value =>
						Common.ContainsUniqueStrings(sys.map(
							value,
							column =>
								column.name
						)),
					'Column names must be unique within columns.'
				)
				columns: StreamColumn[]
			}
		}
	}
	@description('The tags.')
	tags: Common.Tags
}

/* RESOURCES */

// The output tables may not be ready when this rule is deployed.
@retryOn([
	'InvalidOutputTable'
])
resource Insights_dataCollectionRules_ 'Microsoft.Insights/dataCollectionRules@2024-03-11' = {
	kind: 'Direct' // mandatory setting, but not specified in the api spec
	location: settings.location
	name: settings.name
	properties: {
		dataCollectionEndpointId: settings.properties.?dataCollectionEndpointId
		dataFlows: [
			{
				destinations: [
					'Default'
				]
				outputStream: settings.properties.dataFlows[0].outputStream
				streams: [
					'Custom-Direct'
				]
				transformKql: settings.properties.dataFlows[0].transformKql
			}
		]
		description: settings.properties.description
		destinations: {
			logAnalytics: [
				{
					...settings.properties.destinations.logAnalytics[0]
					name: 'Default'
				}
			]
		}
		streamDeclarations: settings.properties.streamDeclarations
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
