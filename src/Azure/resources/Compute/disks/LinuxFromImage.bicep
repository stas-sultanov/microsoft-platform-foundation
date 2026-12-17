metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.Compute/disks resource for a Trusted Launch Linux OS disk created from a pinned platform image or Azure Compute Gallery image version.

Decisions:
- The consumer verifies that the image supports Linux, Generation 2, and Trusted Launch and has no Marketplace purchase plan.
- Leaves disk performance tier, bursting, and sharing to platform defaults.
- Does not support private disk import or export through disk access.
- Entra-authorized disk import and export is incompatible with Azure Backup and Azure Site Recovery.
'''
metadata kind = 'ResourceSpec'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../Authorization/roleAssignments/library.bicep'

import * as Common from '../../library.bicep'

/* TYPES */

@description('The creation data for one of the supported image sources.')
@discriminator('createOption')
@sealed()
type CreationData =
	| CreationDataFromImageGallery
	| CreationDataFromImageMarketplace

@description('The creation data for a pinned Azure Compute Gallery image version.')
@sealed()
type CreationDataFromImageGallery = {
	@description('The selected image source, deployed as the FromImage create option.')
	createOption: 'FromImageGallery'
	@description('The pinned Azure Compute Gallery image version.')
	@validate(
		value =>
			!sys.like(
				value.id,
				'*/versions/latest'
			),
		'The image version must not be "latest".'
	)
	galleryImageReference: Common.ReferenceById
}

@description('The creation data for a pinned Azure Marketplace platform image without a purchase plan.')
@sealed()
type CreationDataFromImageMarketplace = {
	@description('The selected image source, deployed as the FromImage create option.')
	createOption: 'FromImageMarketplace'
	@description('The pinned Azure Marketplace platform image without a purchase plan.')
	@validate(
		value =>
			!sys.like(
				value.id,
				'*/versions/latest'
			),
		'The image version must not be "latest".'
	)
	imageReference: Common.ReferenceById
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
@validate(
	value =>
		value.?zones == null || !sys.contains(
			[
				'Premium_ZRS'
				'StandardSSD_ZRS'
			],
			value.sku.name
		),
	'When sku.name is "Premium_ZRS" or "StandardSSD_ZRS", zones must be null.'
)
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
		@description('The image to create the disk from. It cannot change after creation.')
		creationData: CreationData
		@description('The disk size in GiB. When omitted, the source image size is used. It must not be smaller than the source image size and cannot be reduced.')
		@minValue(1)
		@maxValue(4095)
		diskSizeGB: resourceInput<'Microsoft.Compute/disks@2026-03-02'>.properties.diskSizeGB?
		@description('The network access mode for disk import and export. Enabled allows all networks; Disabled denies all networks.')
		publicNetworkAccess: Common.DataPlanePublicNetworkAccessWithoutPerimeter
	}
	@description('The SKU.')
	@sealed()
	sku: {
		@description('The SKU name.')
		name: (
			| 'Premium_LRS'
			| 'Premium_ZRS'
			| 'StandardSSD_LRS'
			| 'StandardSSD_ZRS')
	}
	@description('The tags.')
	tags: Common.Tags
	@description('The availability zone of a locally redundant disk, or null for a regional or zone-redundant disk. A zonal virtual machine requires a disk in the same zone or a zone-redundant disk; a regional virtual machine requires a regional or zone-redundant disk.\r\nAvailable only when sku.name is "Premium_LRS" or "StandardSSD_LRS".')
	zones:
		| [
			'1'
		]
		| [
			'2'
		]
		| [
			'3'
		]
		| null
}

/* RESOURCES */

resource Compute_disks_ 'Microsoft.Compute/disks@2026-03-02' = {
	location: settings.location
	name: settings.name
	properties: {
		creationData: {
			createOption: 'FromImage'
			galleryImageReference: settings.properties.creationData.?galleryImageReference
			imageReference: settings.properties.creationData.?imageReference
		}
		dataAccessAuthMode: 'AzureActiveDirectory'
		diskSizeGB: settings.properties.?diskSizeGB
		encryption: {
			type: 'EncryptionAtRestWithPlatformKey'
		}
		hyperVGeneration: 'V2'
		networkAccessPolicy: settings.properties.publicNetworkAccess == 'Enabled'
			? 'AllowAll'
			: 'DenyAll'
		osType: 'Linux'
		publicNetworkAccess: settings.properties.publicNetworkAccess
		securityProfile: {
			securityType: 'TrustedLaunch'
		}
	}
	sku: settings.sku
	tags: settings.tags
	zones: settings.?zones
}

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		Compute_disks_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: Compute_disks_
	}
]
