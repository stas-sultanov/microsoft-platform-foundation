metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.Compute/galleries resource.

Decisions:
- Provision the gallery separately from its images and applications.
- Require publisher and license details only for community sharing.
- Require an explicit soft-delete policy with optional grace and retention periods.
'''
metadata kind = 'Resource'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../Authorization/roleAssignments/library.bicep'

import * as Common from '../../library.bicep'

/* TYPES */

@description('The gallery sharing profile.')
@discriminator('permissions')
type SharingProfile =
	| SharingProfileCommunity
	| SharingProfileGroups
	| SharingProfilePrivate

@description('The community gallery sharing profile.')
@sealed()
type SharingProfileCommunity = {
	@description('The community gallery information.')
	@sealed()
	communityGalleryInfo: {
		@description('The URL of the end-user license agreement.')
		@minLength(1)
		eula: string
		@description('The public gallery name prefix.')
		@minLength(1)
		publicNamePrefix: string
		@description('The publisher support email address.')
		@minLength(1)
		publisherContact: string
		@description('The publisher website URL.')
		@minLength(1)
		publisherUri: string
	}
	@description('The gallery sharing permissions.')
	permissions: 'Community'
}

@description('The direct gallery sharing profile.')
@sealed()
type SharingProfileGroups = {
	@description('The gallery sharing permissions.')
	permissions: 'Groups'
}

@description('The private gallery sharing profile.')
@sealed()
type SharingProfilePrivate = {
	@description('The gallery sharing permissions.')
	permissions: 'Private'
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
	identity: Common.Identity
	@description('The geo-location.')
	location: string
	@description('The name.')
	@maxLength(80)
	@minLength(1)
	name: string
	@description('The properties.')
	@sealed()
	properties: {
		@description('The description.')
		description: string
		@description('The sharing profile.')
		sharingProfile: SharingProfile
		@description('The soft deletion policy.')
		@sealed()
		softDeletePolicy: {
			@description('The grace period in days.')
			@maxValue(90)
			@minValue(7)
			gracePeriodInDays: int?
			@description('Specifies whether soft deletion is enabled.')
			isSoftDeleteEnabled: bool
			@description('The retention period in days.')
			@maxValue(365)
			@minValue(7)
			retentionPeriodInDays: int?
		}
	}
	@description('The tags.')
	tags: Common.Tags
}

/* RESOURCES */

resource Compute_galleries_ 'Microsoft.Compute/galleries@2026-03-03' = {
	identity: settings.identity
	location: settings.location
	name: settings.name
	properties: settings.properties
	tags: settings.tags
}

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		Compute_galleries_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: Compute_galleries_
	}
]
