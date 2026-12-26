metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.Insights/autoscaleSettings resource.

Decisions:
- Allow at most one default profile without a schedule.
- Allow either a fixed time window or a recurring schedule per scheduled profile.
- Require each profile's default capacity to fall within its minimum and maximum.
- Use metric-based scaling rules with integer thresholds.
- Allow predictive autoscaling and scale notifications alongside the profiles.
'''
metadata kind = 'Resource'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../Authorization/roleAssignments/library.bicep'

import * as Common from '../../library.bicep'

import * as InsightsDiagnosticSettings from '../diagnosticSettings/library.bicep'

/* TYPES */

@description('A notification sent after scaling.')
type AutoscaleNotification = resourceInput<'Microsoft.Insights/autoscaleSettings@2022-10-01'>.properties.notifications[*]

@description('An autoscale profile with an optional fixed or recurring schedule.')
@sealed()
type AutoscaleProfile = {
	@description('The instance count limits and default capacity.')
	@validate(
		value =>
			sys.int(value.minimum) <= sys.int(value.default) && sys.int(value.default) <= sys.int(value.maximum),
		'default must be between minimum and maximum, inclusive.'
	)
	capacity: ScaleCapacity
	@description('The time window for a one-time profile.')
	fixedDate: TimeWindow?
	@description('The profile name.')
	name: string
	@description('The recurring profile schedule.')
	recurrence: Recurrence?
	@description('The metric-based scaling rules.')
	rules: ScaleRules
}

@description('The profiles of an autoscale setting.')
@maxLength(20)
type AutoscaleProfiles = AutoscaleProfile[]

@description('A day of the week in a recurring schedule.')
type DayOfWeek =
	| 'Friday'
	| 'Monday'
	| 'Saturday'
	| 'Sunday'
	| 'Thursday'
	| 'Tuesday'
	| 'Wednesday'

@description('An hour on the 24-hour clock.')
@minValue(0)
@maxValue(23)
type Hour = int

@description('The metric condition that triggers scaling.')
@sealed()
type MetricTrigger = {
	@description('The metric dimension filters.')
	dimensions: ScaleRuleMetricDimension[]?
	@description('Specifies whether the metric is divided by the instance count.')
	dividePerInstance: bool?
	@description('The metric name.')
	metricName: string
	@description('The metric namespace.')
	metricNamespace: string?
	@description('The region of the monitored resource.')
	metricResourceLocation: string?
	@description('The resource ID of the monitored resource.')
	metricResourceUri: string
	@description('The comparison operator.')
	operator: resourceInput<'Microsoft.Insights/autoscaleSettings@2022-10-01'>.properties.profiles[*].rules[*].metricTrigger.operator
	@description('The statistic used to combine metrics across instances.')
	statistic: resourceInput<'Microsoft.Insights/autoscaleSettings@2022-10-01'>.properties.profiles[*].rules[*].metricTrigger.statistic
	@description('The metric threshold.')
	threshold: int
	@description('The aggregation applied over the evaluation window.')
	timeAggregation: resourceInput<'Microsoft.Insights/autoscaleSettings@2022-10-01'>.properties.profiles[*].rules[*].metricTrigger.timeAggregation
	@description('The metric sampling interval in ISO 8601 format.')
	@validate(
		value =>
			sys.dateTimeToEpoch(sys.dateTimeAdd(
				'1970-01-01T00:00:00Z',
				value
			)) >= 60 && sys.dateTimeToEpoch(sys.dateTimeAdd(
				'1970-01-01T00:00:00Z',
				value
			)) <= 43200,
		'timeGrain must be between 1 minute and 12 hours, inclusive.'
	)
	timeGrain: string
	@description('The metric evaluation window in ISO 8601 format.')
	@validate(
		value =>
			sys.dateTimeToEpoch(sys.dateTimeAdd(
				'1970-01-01T00:00:00Z',
				value
			)) >= 300 && sys.dateTimeToEpoch(sys.dateTimeAdd(
				'1970-01-01T00:00:00Z',
				value
			)) <= 43200,
		'timeWindow must be between 5 minutes and 12 hours, inclusive.'
	)
	timeWindow: string
}

@description('A minute past the hour.')
@minValue(0)
@maxValue(59)
type Minute = int

@description('The predictive autoscale policy.')
type PredictiveAutoscalePolicy = resourceInput<'Microsoft.Insights/autoscaleSettings@2022-10-01'>.properties.predictiveAutoscalePolicy

@description('The configurable properties of a Microsoft.Insights/autoscaleSettings resource.')
@sealed()
type Properties = {
	@description('Specifies whether autoscaling is enabled.')
	enabled: bool?
	@description('The autoscale setting name.')
	name: string?
	@description('The notifications sent after scaling.')
	notifications: AutoscaleNotification[]?
	@description('The predictive autoscale policy.')
	predictiveAutoscalePolicy: PredictiveAutoscalePolicy?
	@description('The scaling profiles. A profile without a schedule is the default.')
	@validate(
		value =>
			sys.empty(sys.filter(
				value,
				profile =>
					profile.?fixedDate != null && profile.?recurrence != null
			)) && sys.length(sys.filter(
				value,
				profile =>
					profile.?fixedDate == null && profile.?recurrence == null
			)) <= 1,
		'''
At most one of fixedDate or recurrence may be specified for each profile.
At most one profile may omit both fixedDate and recurrence.
'''
	)
	profiles: AutoscaleProfiles
	@description('The region of the resource to scale.')
	targetResourceLocation: string?
	@description('The resource ID of the resource to scale.')
	targetResourceUri: string?
}

@description('A recurring autoscale profile schedule.')
@sealed()
type Recurrence = {
	@description('The recurrence frequency.')
	frequency: resourceInput<'Microsoft.Insights/autoscaleSettings@2022-10-01'>.properties.profiles[*].recurrence.frequency
	@description('The local times when the profile starts.')
	schedule: RecurrentSchedule
}

@description('The days and local times when a recurring profile starts.')
@sealed()
type RecurrentSchedule = {
	@description('The days of the week.')
	days: DayOfWeek[]
	@description('The hours on the 24-hour clock.')
	hours: Hour[]
	@description('The minutes past the hour.')
	minutes: Minute[]
	@description('The time zone of the schedule.')
	timeZone: string
}

@description('The action taken when the metric condition is met.')
@sealed()
type ScaleAction = {
	@description('The delay between scaling actions in ISO 8601 format.')
	@validate(
		value =>
			sys.dateTimeToEpoch(sys.dateTimeAdd(
				'1970-01-01T00:00:00Z',
				value
			)) >= 60 && sys.dateTimeToEpoch(sys.dateTimeAdd(
				'1970-01-01T00:00:00Z',
				value
			)) <= 604800,
		'cooldown must be between 1 minute and 7 days, inclusive.'
	)
	cooldown: string
	@description('The scaling direction.')
	direction: resourceInput<'Microsoft.Insights/autoscaleSettings@2022-10-01'>.properties.profiles[*].rules[*].scaleAction.direction
	@description('The scaling action type.')
	type: resourceInput<'Microsoft.Insights/autoscaleSettings@2022-10-01'>.properties.profiles[*].rules[*].scaleAction.type
	@description('The magnitude of the scaling action.')
	@validate(
		value =>
			value == null || sys.int(value!) >= 1,
		'When value is specified, value must be at least 1.'
	)
	value: string?
}

@description('The instance count limits and default capacity.')
@sealed()
type ScaleCapacity = {
	@description('The default instance count when metrics are unavailable.')
	default: string
	@description('The maximum instance count.')
	maximum: string
	@description('The minimum instance count.')
	minimum: string
}

@description('A metric trigger and its scaling action.')
@sealed()
type ScaleRule = {
	@description('The metric condition that triggers scaling.')
	metricTrigger: MetricTrigger
	@description('The action taken when the condition is met.')
	scaleAction: ScaleAction
}

@description('A dimension filter for an autoscale metric.')
type ScaleRuleMetricDimension = resourceInput<'Microsoft.Insights/autoscaleSettings@2022-10-01'>.properties.profiles[*].rules[*].metricTrigger.dimensions[*]

@description('The metric-based rules in an autoscale profile.')
@maxLength(10)
type ScaleRules = ScaleRule[]

@description('The time window for a one-time autoscale profile.')
type TimeWindow = resourceInput<'Microsoft.Insights/autoscaleSettings@2022-10-01'>.properties.profiles[*].fixedDate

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
	@maxLength(260)
	name: string
	@description('The configurable properties.')
	properties: Properties
	@description('The tags.')
	tags: Common.Tags
}

/* RESOURCES */

resource Insights_autoscaleSettings_ 'Microsoft.Insights/autoscaleSettings@2022-10-01' = {
	location: settings.location
	name: settings.name
	properties: settings.properties
	tags: settings.tags
}

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		Insights_autoscaleSettings_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: Insights_autoscaleSettings_
	}
]

#disable-next-line use-recent-api-versions // The preview version is required for logAnalyticsDestinationType.
resource Insights_diagnosticSettings_ 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = [
	for item in extensions.Insights.diagnosticSettings: {
		name: item.name
		properties: item.properties
		scope: Insights_autoscaleSettings_
	}
]
