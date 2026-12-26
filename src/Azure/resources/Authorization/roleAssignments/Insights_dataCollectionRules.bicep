metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = 'Provisions role assignments for a resource of Microsoft.Insights/dataCollectionRules type.'
metadata kind = 'ResourceExtension'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from 'library.bicep'

/* PARAMETERS */

@description('The name of the Microsoft.Insights/dataCollectionRules resource.')
@minLength(1)
param name string

@description('Collection of role assignments.')
param roleAssignments AuthorizationRoleAssignments.ResourceInput[]

/* EXISTING RESOURCES */

resource Insights_dataCollectionRules_ 'Microsoft.Insights/dataCollectionRules@2024-03-11' existing = {
	name: name
}

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		Insights_dataCollectionRules_.id,
		roleAssignments
	): {
		name: item.name
		properties: item.properties
		scope: Insights_dataCollectionRules_
	}
]
