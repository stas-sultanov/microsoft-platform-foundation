metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.Insights/components resource for monitoring backend services.

Decisions:
- Use workspace-based Application Insights with an existing Log Analytics workspace.
- Set both the component kind and application type to "web".
- Require an explicit IP masking choice.
'''
metadata kind = 'ResourceSpec'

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
	@description('The geo-location.')
	location: string
	@description('The name.')
	@minLength(1)
	@maxLength(260)
	name: string
	@description('The configurable properties.')
	@sealed()
	properties: {
		@description('Specifies whether IP address masking is disabled.')
		disableIpMasking: bool
		@description('The network access type for ingestion.')
		publicNetworkAccessForIngestion: Common.DataPlanePublicNetworkAccessWithoutPerimeter
		@description('The network access type for query.')
		publicNetworkAccessForQuery: Common.DataPlanePublicNetworkAccessWithoutPerimeter
		@description('The ID of the Microsoft.OperationalInsights/workspaces resource.')
		workspaceResourceId: string
	}
	@description('The tags.')
	tags: Common.Tags
}

/* RESOURCES */

resource Insights_components_ 'Microsoft.Insights/components@2020-02-02' = {
	kind: 'web'
	location: settings.location
	name: settings.name
	properties: {
		Application_Type: 'web'
		DisableIpMasking: settings.properties.disableIpMasking
		DisableLocalAuth: true
		publicNetworkAccessForIngestion: settings.properties.publicNetworkAccessForIngestion
		publicNetworkAccessForQuery: settings.properties.publicNetworkAccessForQuery
		WorkspaceResourceId: settings.properties.workspaceResourceId
	}
	tags: settings.tags
}

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		Insights_components_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: Insights_components_
	}
]
