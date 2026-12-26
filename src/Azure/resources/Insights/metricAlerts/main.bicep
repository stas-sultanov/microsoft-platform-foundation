metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.Insights/metricAlerts resource.

Decisions:
- Use static thresholds for single-resource metric criteria.
- Support static and dynamic thresholds for multi-resource metrics and PromQL queries.
- Support web test availability alerts based on the number of failed locations.
- Allow PromQL alerts to specify a firing delay and automatic resolution settings.
- Keep action properties separate from custom alert payload properties.
- Exclude combined system-assigned and user-assigned identities.
'''
metadata kind = 'Resource'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../Authorization/roleAssignments/library.bicep'

import * as Common from '../../library.bicep'

/* TYPES */

@description('A metric dimension filter.')
@sealed()
type MetricDimension = {
	@description('The dimension name.')
	name: string
	@description('The dimension filter operator.')
	operator:
		| 'Exclude'
		| 'Include'
	@description('The dimension values.')
	values: string[]
}

/* TYPES - ALERT CRITERIA */

@description('The criteria that activate the alert.')
@discriminator('odata.type')
type AlertCriteria =
	| AlertCriteriaMultipleResourceMultipleMetricCriteria
	| AlertCriteriaPromQLCriteria
	| AlertCriteriaSingleResourceMultipleMetricCriteria
	| AlertCriteriaWebtestLocationAvailabilityCriteria

@description('Metric criteria for multiple resources.')
@sealed()
type AlertCriteriaMultipleResourceMultipleMetricCriteria = {
	@description('The metric conditions that must all be met.')
	allOf: MultiMetricCriterion[]?
	@description('The alert criteria type.')
	'odata.type': 'Microsoft.Azure.Monitor.MultipleResourceMultipleMetricCriteria'
}

@description('PromQL alert criteria.')
@sealed()
type AlertCriteriaPromQLCriteria = {
	@description('The PromQL conditions that must all be met.')
	allOf: PromQLCriterion[]?
	@description('The duration of the failing condition.')
	@sealed()
	failingPeriods: {
		@description('The time the condition must remain true before the alert fires.')
		for: string
	}?
	@description('The alert criteria type.')
	'odata.type': 'Microsoft.Azure.Monitor.PromQLCriteria'
}

@description('Metric criteria for a single resource.')
@sealed()
type AlertCriteriaSingleResourceMultipleMetricCriteria = {
	@description('The metric conditions that must all be met.')
	allOf: MetricCriterion[]?
	@description('The alert criteria type.')
	'odata.type': 'Microsoft.Azure.Monitor.SingleResourceMultipleMetricCriteria'
}

@description('Availability criteria for an Application Insights web test.')
@sealed()
type AlertCriteriaWebtestLocationAvailabilityCriteria = {
	@description('The ID of the Microsoft.Insights/components resource.')
	componentId: string
	@description('The number of failed test locations that triggers the alert.')
	failedLocationCount: int
	@description('The alert criteria type.')
	'odata.type': 'Microsoft.Azure.Monitor.WebtestLocationAvailabilityCriteria'
	@description('The ID of the Microsoft.Insights/webtests resource.')
	webTestId: string
}

/* TYPES - METRIC CRITERIA */

@description('A metric condition for a single resource.')
@sealed()
type MetricCriterion = {
	@description('The threshold criterion type.')
	criterionType:
		| 'DynamicThresholdCriterion'
		| 'StaticThresholdCriterion'
	@description('The metric dimensions to filter.')
	dimensions: MetricDimension[]?
	@description('The metric name.')
	metricName: string
	@description('The metric namespace.')
	metricNamespace: string?
	@description('The criterion name.')
	name: string
	@description('The threshold comparison operator.')
	operator: string
	@description('Specifies whether validation of the metric is skipped.')
	skipMetricValidation: bool?
	@description('The threshold that activates the alert.')
	threshold: int
	@description('The aggregation applied to the metric over time.')
	timeAggregation: string
}

@description('A metric condition for a multi-resource alert.')
@discriminator('criterionType')
type MultiMetricCriterion =
	| MultiMetricCriterionDynamicThresholdCriterion
	| MultiMetricCriterionStaticThresholdCriterion

@description('A metric condition with a dynamic threshold.')
@sealed()
type MultiMetricCriterionDynamicThresholdCriterion = {
	@description('The sensitivity of the dynamic threshold.')
	alertSensitivity: string
	@description('The threshold criterion type.')
	criterionType: 'DynamicThresholdCriterion'
	@description('The metric dimensions to filter.')
	dimensions: MetricDimension[]?
	@description('The evaluation periods used to detect threshold violations.')
	@sealed()
	failingPeriods: {
		@description('The minimum number of violations that triggers the alert.')
		minFailingPeriodsToAlert: int
		@description('The number of periods evaluated.')
		numberOfEvaluationPeriods: int
	}
	@description('The start time for learning the metric history in ISO 8601 format.')
	ignoreDataBefore: string?
	@description('The metric name.')
	metricName: string
	@description('The metric namespace.')
	metricNamespace: string?
	@description('The criterion name.')
	name: string
	@description('The threshold comparison operator.')
	operator: string
	@description('Specifies whether validation of the metric is skipped.')
	skipMetricValidation: bool?
	@description('The aggregation applied to the metric over time.')
	timeAggregation: string
}

@description('A metric condition with a static threshold.')
@sealed()
type MultiMetricCriterionStaticThresholdCriterion = {
	@description('The threshold criterion type.')
	criterionType: 'StaticThresholdCriterion'
	@description('The metric dimensions to filter.')
	dimensions: MetricDimension[]?
	@description('The metric name.')
	metricName: string
	@description('The metric namespace.')
	metricNamespace: string?
	@description('The criterion name.')
	name: string
	@description('The threshold comparison operator.')
	operator: string
	@description('Specifies whether validation of the metric is skipped.')
	skipMetricValidation: bool?
	@description('The threshold that activates the alert.')
	threshold: int
	@description('The aggregation applied to the metric over time.')
	timeAggregation: string
}

/* TYPES - PROMQL CRITERIA */

@description('A PromQL query condition.')
@discriminator('criterionType')
type PromQLCriterion =
	| PromQLCriterionDynamicThresholdCriterion
	| PromQLCriterionStaticThresholdCriterion

@description('A PromQL query with a dynamic threshold.')
@sealed()
type PromQLCriterionDynamicThresholdCriterion = {
	@description('The sensitivity of the dynamic threshold.')
	alertSensitivity: string
	@description('The threshold criterion type.')
	criterionType: 'DynamicThresholdCriterion'
	@description('The start time for learning the metric history in ISO 8601 format.')
	ignoreDataBefore: string?
	@description('The criterion name.')
	name: string
	@description('The threshold comparison operator.')
	operator: string
	@description('The PromQL query.')
	query: string
}

@description('A PromQL query with a static threshold.')
@sealed()
type PromQLCriterionStaticThresholdCriterion = {
	@description('The threshold criterion type.')
	criterionType: 'StaticThresholdCriterion'
	@description('The criterion name.')
	name: string
	@description('The PromQL query.')
	query: string
}

/* PARAMETERS */

@description('The extensions settings.')
@sealed()
param extensions {
	@sealed()
	Authorization: {
		roleAssignments: AuthorizationRoleAssignments.ResourceInput[]
	}?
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
	@minLength(1)
	@maxLength(260)
	name: string
	@description('The configurable properties.')
	@sealed()
	properties: {
		@description('The properties passed to the alert actions.')
		actionProperties: {
			*: string
		}?
		@description('The actions performed when the alert fires or resolves.')
		actions: resourceInput<'Microsoft.Insights/metricAlerts@2026-01-01'>.properties.actions?
		@description('Specifies whether the alert resolves automatically.')
		autoMitigate: bool?
		@description('The alert criteria.')
		criteria: AlertCriteria
		@description('The custom properties of the alert payload.')
		customProperties: {
			*: string
		}?
		@description('The alert description.')
		description: string?
		@description('Specifies whether the alert rule is enabled.')
		enabled: bool
		@description('The evaluation frequency in ISO 8601 format.')
		evaluationFrequency: string
		@description('The resolution settings for PromQL alerts.')
		resolveConfiguration: resourceInput<'Microsoft.Insights/metricAlerts@2026-01-01'>.properties.resolveConfiguration?
		@description('The resource IDs monitored by the alert.')
		scopes: string[]
		@description('The alert severity.')
		severity: int
		@description('The region of the monitored resources.')
		targetResourceRegion: string?
		@description('The type of the monitored resources.')
		targetResourceType: string?
		@description('The evaluation window in ISO 8601 format.')
		windowSize: string?
	}
	@description('The tags.')
	tags: Common.Tags
}

/* RESOURCES */

resource Insights_metricAlerts_ 'Microsoft.Insights/metricAlerts@2026-01-01' = {
	identity: settings.identity
	location: settings.location
	name: settings.name
	properties: settings.properties
	tags: settings.tags
}

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		Insights_metricAlerts_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: Insights_metricAlerts_
	}
]
