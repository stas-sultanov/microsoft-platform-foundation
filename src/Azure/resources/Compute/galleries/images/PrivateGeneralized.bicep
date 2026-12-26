metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.Compute/galleries/images resource for a generalized VM image in a private gallery.

Decisions:
- Use Generation 2 with Trusted Launch.
- Require an explicit image architecture and operating system.
- Declare support for both SCSI and NVMe disk controllers.
- Declare support for accelerated networking.
- Require an explicit declaration of hibernation support.
- Prevent changes to image features after creation.
'''
metadata kind = 'ResourceSpec'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../../Authorization/roleAssignments/library.bicep'

import * as Common from '../../../library.bicep'

/* PARAMETERS */

@description('The extensions settings.')
@sealed()
param extensions {
	@sealed()
	Authorization: {
		roleAssignments: AuthorizationRoleAssignments.ResourceInput[]
	}?
}

@description('The name of the parent Microsoft.Compute/galleries resource.')
@maxLength(80)
@minLength(1)
param parentName string

@description('The resource settings.')
@sealed()
param settings {
	@description('The geo-location.')
	location: string
	@description('The name.')
	@minLength(1)
	@maxLength(80)
	name: string
	@description('The configurable properties.')
	@sealed()
	properties: {
		@description('The architecture of the image. Applicable to OS disks only.')
		architecture:
			| 'Arm64'
			| 'x64'
		@description('The description of this gallery image definition resource.')
		description: string
		@description('Describes the disallowed disk types.')
		disallowed: resourceInput<'Microsoft.Compute/galleries/images@2026-03-03'>.properties.disallowed?
		@description('The end of life date of the gallery image definition.')
		endOfLifeDate: string?
		@description('A list of gallery image features.')
		@sealed()
		features: {
			@description('Specifies whether the gallery image definition supports hibernation.')
			IsHibernateSupported: bool
		}
		@description('The gallery image definition identifier.')
		identifier: resourceInput<'Microsoft.Compute/galleries/images@2026-03-03'>.properties.identifier
		@description('The type of the OS included in the image.')
		osType: resourceInput<'Microsoft.Compute/galleries/images@2026-03-03'>.properties.osType
		@description('The properties describe the recommended machine configuration for this Image Definition.')
		recommended: resourceInput<'Microsoft.Compute/galleries/images@2026-03-03'>.properties.recommended?
	}
	@description('The tags.')
	tags: Common.Tags
}

/* VARIABLES */

@description('The features of the gallery image.')
var features = [
	{
		// NVMe-only currently is not supported.
		name: 'DiskControllerTypes'
		value: 'SCSI, NVMe'
	}
	{
		name: 'IsAcceleratedNetworkSupported'
		value: 'True'
	}
	{
		name: 'IsHibernateSupported'
		value: settings.properties.features.IsHibernateSupported
			? 'True'
			: 'False'
	}
	{
		name: 'SecurityType'
		value: 'TrustedLaunch'
	}
]

/* EXISTING RESOURCES */

resource Compute_galleries_ 'Microsoft.Compute/galleries@2026-03-03' existing = {
	name: parentName
}

/* RESOURCES */

resource Compute_galleries_images_ 'Microsoft.Compute/galleries/images@2026-03-03' = {
	location: settings.location
	name: settings.name
	parent: Compute_galleries_
	properties: {
		allowUpdateImage: false
		architecture: settings.properties.architecture
		description: settings.properties.?description
		disallowed: settings.properties.?disallowed
		endOfLifeDate: settings.properties.?endOfLifeDate
		features: features
		hyperVGeneration: 'V2'
		identifier: settings.properties.identifier
		osState: 'Generalized'
		osType: settings.properties.osType
		recommended: settings.properties.?recommended
	}
	tags: settings.tags
}

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		Compute_galleries_images_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: Compute_galleries_images_
	}
]
