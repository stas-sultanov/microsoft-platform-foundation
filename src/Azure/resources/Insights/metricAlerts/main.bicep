metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = 'Provisions a Microsoft.Insights/metricAlerts resource with extensions.'
metadata kind = 'Resource'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../Authorization/roleAssignments/library.bicep'

import * as Common from '../../library.bicep'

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
	name: string
	@description('The configurable properties.')
	@validate(
		value =>
			sys.empty(sys.filter(
				value.criteria.?allOf ?? [],
				criterion =>
					!sys.empty(sys.filter(
						criterion.?dimensions ?? [],
						dimension =>
							dimension.operator != 'Include' && dimension.operator != 'Exclude'
					))
			)),
		'Each dimension operator must be "Include" or "Exclude".'
	)
	properties: resourceInput<'Microsoft.Insights/metricAlerts@2026-01-01'>.properties
	@description('The tags.')
	tags: resourceInput<'Microsoft.Insights/metricAlerts@2026-01-01'>.tags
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
