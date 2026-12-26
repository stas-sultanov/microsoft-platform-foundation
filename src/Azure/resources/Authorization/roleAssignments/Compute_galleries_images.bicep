metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = 'Provisions role assignments for a resource of Microsoft.Compute/galleries/images type.'
metadata kind = 'ResourceExtension'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from 'library.bicep'

/* PARAMETERS */

@description('The name of the Microsoft.Compute/galleries/images resource.')
@minLength(1)
@maxLength(80)
param galleryImageName string

@description('The name of the Microsoft.Compute/galleries resource.')
@minLength(1)
@maxLength(80)
param galleryName string

@description('Collection of role assignments.')
param roleAssignments AuthorizationRoleAssignments.ResourceInput[]

/* EXISTING RESOURCES */

resource Compute_galleries_ 'Microsoft.Compute/galleries@2026-03-03' existing = {
	name: galleryName
	resource images_ 'images' existing = {
		name: galleryImageName
	}
}

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		Compute_galleries_::images_.id,
		roleAssignments
	): {
		name: item.name
		properties: item.properties
		scope: Compute_galleries_::images_
	}
]
