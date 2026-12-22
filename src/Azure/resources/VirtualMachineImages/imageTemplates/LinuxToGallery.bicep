metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.VirtualMachineImages/imageTemplates resource for building Linux images.

Decisions:
- The source is Linux image.
- The target is Compute Gallery.
'''
metadata kind = 'ResourceSpec'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../Authorization/roleAssignments/library.bicep'

import * as Common from '../../library.bicep'

import * as ImageTemplates from './library.bicep'

/* FUNCTIONS */

@description('Checks whether the platform image resolves to the latest version at build time.')
func IsLatestPlatformImage(
	source ImageTemplates.ImageTemplateSourcePlatformImage
) bool =>
	sys.toLower(source.?version ?? '') == 'latest'

@description('Checks whether the gallery source tracks the latest version of an image that is not a distribution target.')
func IsValidGalleryTriggerSource(
	source ImageTemplates.ImageTemplateSourceSharedImageVersion,
	distribute ImageTemplates.ImageTemplateDistributorSharedImage[]
) bool =>
	sys.endsWith(
		sys.toLower(source.imageVersionId),
		'/versions/latest'
	) && sys.empty(sys.filter(
		distribute,
		distributor =>
			sys.toLower('${distributor.galleryImageId}/versions/latest') == sys.toLower(source.imageVersionId)
	))

/* PARAMETERS */

@description('The extensions settings.')
@sealed()
param extensions {
	@sealed()
	Authorization: {
		roleAssignments: AuthorizationRoleAssignments.ResourceInput[]
	}?
}

@description('The child resources.')
@sealed()
@validate(
	value =>
		sys.empty(value.?triggers ?? []) || (settings.properties.source.type == 'PlatformImage'
			? IsLatestPlatformImage(settings.properties.source)
			: settings.properties.source.type == 'SharedImageVersion'
					? IsValidGalleryTriggerSource(
							settings.properties.source,
							settings.properties.distribute
						)
					: false),
	'When triggers is specified, source must be a PlatformImage with version "latest" or a SharedImageVersion with imageVersionId ending in "/versions/latest".\nWhen triggers is specified and source is a SharedImageVersion, galleryImageId values must differ from the source image definition ID.'
)
param resources {
	triggers: [
		@sealed()
		{
			@description('The name.')
			@maxLength(64)
			@minLength(1)
			name: string
			@description('The properties.')
			properties: resourceInput<'Microsoft.VirtualMachineImages/imageTemplates/triggers@2025-10-01'>.properties
		}
	]?
}?

@description('The resource settings.')
@sealed()
@validate(
	value =>
		sys.empty(sys.filter(
			value.properties.distribute,
			distributor =>
				sys.toLower(distributor.targetRegions[?0].?name ?? '') != sys.toLower(value.location)
		)),
	'The first targetRegions name must match settings.location for each distributor.'
)
param settings {
	@description('The identity.')
	@validate(
		value =>
			sys.length(sys.items(value.userAssignedIdentities)) == 1,
		'identity.userAssignedIdentities must contain exactly one entry.'
	)
	identity: Common.IdentityUserAssigned
	@description('The geo-location.')
	location: string
	@description('The name.')
	@maxLength(64)
	@minLength(1)
	name: string
	@description('The configurable properties.')
	@sealed()
	properties: {
		@description('Optional array of additional data disks to be added to the image.')
		additionalDataDisks: resourceInput<'Microsoft.VirtualMachineImages/imageTemplates@2025-10-01'>.properties.additionalDataDisks?
		@description('Specifies whether the image template build runs automatically on template creation or update.')
		autoRun: resourceInput<'Microsoft.VirtualMachineImages/imageTemplates@2025-10-01'>.properties.autoRun
		@description('Maximum duration to wait while building the image template in minutes.')
		@minValue(6)
		@maxValue(960)
		buildTimeoutInMinutes: int?
		@description('The customization steps.')
		customize: ImageTemplates.PipelineStep[]
		@description('The distribution targets where the image output needs to go to. RunOutput names must be unique across distributors.')
		@minLength(1)
		@validate(
			value =>
				Common.ContainsUniqueStrings(sys.map(
					value,
					distributor =>
						distributor.runOutputName
				)),
			'runOutputName values must be unique across distributors.'
		)
		distribute: ImageTemplates.ImageTemplateDistributorSharedImage[]
		@description('Error handling options upon a build failure.')
		@sealed()
		errorHandling: {
			@description('The action on a customizer error.')
			onCustomizerError: ImageTemplates.OnErrorAction
			@description('The action on a validation error.')
			onValidationError: ImageTemplates.OnErrorAction
		}
		@description('Tags that will be applied to resources created by the service.')
		managedResourceTags: Common.Tags
		@description('Specifies optimization to be performed on the image.')
		optimize: resourceInput<'Microsoft.VirtualMachineImages/imageTemplates@2025-10-01'>.properties.optimize?
		@description('Specifies the properties used to describe the source image.')
		source: ImageTemplates.ImageTemplateSource
		@description('The ID of the Microsoft.Resources/resourceGroups resource.')
		stagingResourceGroup: string
		@description('Configuration options and validations to be performed on the resulting image.')
		@sealed()
		validate: {
			@description('Specifies whether distribution continues after validation failure.')
			continueDistributeOnFailure: bool
			@description('The validation steps performed in the virtual machine.')
			inVMValidations: ImageTemplates.PipelineStep[]
			@description('Specifies whether only the source image is validated.')
			sourceValidationOnly: bool
		}
		@description('Describes how the virtual machine is set up to build images.')
		@sealed()
		vmProfile: {
			@description('The OS disk size in GB.')
			@minValue(0)
			osDiskSizeGB: int?
			@description('The IDs of the Microsoft.ManagedIdentity/userAssignedIdentities resources for the build and validation VMs.')
			userAssignedIdentities: string[]?
			@description('The size of the build and validation VMs.')
			vmSize: string?
			@description('The virtual network configuration.')
			@sealed()
			@validate(
				value =>
					value == null || value.?containerInstanceSubnetId == null || (value.?subnetId != null && value.?proxyVmSize == null),
				'When containerInstanceSubnetId is specified, subnetId must be specified and proxyVmSize must not be specified.'
			)
			vnetConfig: {
				@description('The ID of the Microsoft.Network/virtualNetworks/subnets resource for the container instance.')
				containerInstanceSubnetId: string?
				@description('The size of the proxy VM.')
				proxyVmSize: string?
				@description('The ID of the Microsoft.Network/virtualNetworks/subnets resource for the build VM.')
				subnetId: string?
			}?
		}?
	}
	@description('The tags.')
	tags: Common.Tags
}

/* RESOURCES */

resource VirtualMachineImages_imageTemplates_ 'Microsoft.VirtualMachineImages/imageTemplates@2025-10-01' = {
	identity: settings.identity
	location: settings.location
	name: settings.name
	properties: {
		additionalDataDisks: settings.properties.?additionalDataDisks
		autoRun: settings.properties.autoRun
		buildTimeoutInMinutes: settings.properties.?buildTimeoutInMinutes
		customize: sys.map(
			settings.properties.customize,
			item =>
				ImageTemplates.ToImageTemplateCustomizer(item)
		)
		distribute: settings.properties.distribute
		errorHandling: settings.properties.?errorHandling
		managedResourceTags: settings.properties.managedResourceTags
		optimize: settings.properties.?optimize
		source: settings.properties.source
		stagingResourceGroup: settings.properties.stagingResourceGroup
		validate: sys.shallowMerge([
			settings.properties.validate
			{
				inVMValidations: sys.map(
					settings.properties.validate.inVMValidations,
					item =>
						ImageTemplates.ToImageTemplateInVMValidator(item)
				)
			}
		])
		vmProfile: settings.properties.?vmProfile
	}
	tags: settings.tags
}

resource VirtualMachineImages_imageTemplates_triggers_ 'Microsoft.VirtualMachineImages/imageTemplates/triggers@2025-10-01' = [
	for item in resources.?triggers ?? []: {
		name: item.name
		parent: VirtualMachineImages_imageTemplates_
		properties: item.properties
	}
]
/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		VirtualMachineImages_imageTemplates_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: VirtualMachineImages_imageTemplates_
	}
]
