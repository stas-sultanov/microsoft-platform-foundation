metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = 'Provides reusable types for Microsoft.Insights/diagnosticSettings resources.'
metadata kind = 'Library'

/* TYPES */

@description('The log settings of a Microsoft.Insights/diagnosticSettings resource.')
@export()
@sealed()
type LogSettings = {
	@description('The category.')
	category: string?
	@description('The category group.')
	categoryGroup: string?
	@description('Specifies whether the log category is enabled.')
	enabled: bool
}

@description('The metric settings of a Microsoft.Insights/diagnosticSettings resource.')
@export()
@sealed()
type MetricSettings = {
	@description('The category.')
	category: string
	@description('Specifies whether the metric category is enabled.')
	enabled: bool
	@description('The time grain in ISO 8601 format.')
	timeGrain: string?
}

@description('The configuration of a Microsoft.Insights/diagnosticSettings resource, excluding Marketplace partner destinations and diagnostic retention policies.')
@export()
@sealed()
type Resource = {
	@description('The name.')
	name: string
	@description('The properties.')
	@sealed()
	@validate(
		value => value.?storageAccountId != null || value.?workspaceId != null,
		'At least one of storageAccountId or workspaceId must be specified.'
	)
	properties: {
		@description('The Log Analytics destination type.')
		logAnalyticsDestinationType: resourceInput<'Microsoft.Insights/diagnosticSettings@2021-05-01-preview'>.properties.logAnalyticsDestinationType?
		@description('The list of logs settings.')
		@validate(
			value => sys.empty(sys.filter(value ?? [], item => (item.?category == null) == (item.?categoryGroup == null))),
			'Exactly one of category or categoryGroup must be specified for each log setting.'
		)
		logs: LogSettings[]?
		@description('The list of metric settings.')
		metrics: MetricSettings[]?
		@description('The ID of the Microsoft.Storage/storageAccounts resource.')
		storageAccountId: string?
		@description('The ID of the Microsoft.OperationalInsights/workspaces resource.')
		workspaceId: string?
	}
}

@description('The input configuration of a Microsoft.Insights/diagnosticSettings resource.')
@export()
@sealed()
type ResourceInput = {
	@description('The name.')
	name: string
	@description('The configurable properties.')
	@sealed()
	properties: {
		@description('The list of logs settings.')
		@validate(
			value => sys.empty(sys.filter(value ?? [], item => (item.?category == null) == (item.?categoryGroup == null))),
			'Exactly one of category or categoryGroup must be specified for each log setting.'
		)
		logs: LogSettings[]?
		@description('The list of metric settings.')
		metrics: MetricSettings[]?
	}
}

/* FUNCTIONS */

@description('Creates Resource with Log Analytics Workspace destination.')
@export()
func CreateWithLogAnalyticsWorkspace(
	resourceInput ResourceInput,
	workspaceId string
) Resource => {
	name: resourceInput.name
	properties: {
		logAnalyticsDestinationType: 'Dedicated'
		logs: resourceInput.properties.?logs
		metrics: resourceInput.properties.?metrics
		workspaceId: workspaceId
	}
}
