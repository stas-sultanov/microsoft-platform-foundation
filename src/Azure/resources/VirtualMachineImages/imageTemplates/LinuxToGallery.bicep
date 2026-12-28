metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.VirtualMachineImages/imageTemplates resource for building Linux images for Azure Compute Gallery.

Decisions:
- Require exactly one user-assigned identity for the image template.
- Allow managed images, Marketplace images, or gallery image versions as build sources.
- Allow a single source-image trigger only for a platform or gallery image tracking the latest version.
- Exclude the triggering gallery image definition from distribution targets.
- Support file transfers and inline or file-based shell scripts in both customization and in-VM validation.
- Require a staging resource group and separate tags for managed build resources.
- Require separate failure policies for customization and validation.
- Require an explicit automatic build policy.
- Require an explicit choice between source-only and full validation.
- Require an explicit decision on distribution after validation failures.
- Publish only to Azure Compute Gallery with a unique output name per distributor.
- Require each distributor's distinct target regions to start with the build region.
- Configure replica counts per region and versioning per distributor.
- Require a build subnet and exclude proxy VM sizing when using a container instance subnet.
'''
metadata kind = 'ResourceSpec'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../Authorization/roleAssignments/library.bicep'

import * as Common from '../../library.bicep'

/* TYPES */

@description('Specifies the action to take on an error.')
type OnErrorAction =
	| 'abort'
	| 'cleanup'

@description('The configuration of a Microsoft.VirtualMachineImages/imageTemplates/triggers resource.')
@sealed()
type TriggerResource = {
	@description('The name.')
	@maxLength(64)
	@minLength(1)
	name: string
	@description('The trigger properties.')
	@sealed()
	properties: {
		@description('The kind of event that triggers an image build.')
		kind: 'SourceImage'
	}
}

/* TYPES - ImageTemplateDistributor */

@description('Represents a shared image distributor in an image template.')
@sealed()
type ImageTemplateDistributorSharedImage = {
	@description('Tags that will be applied to the artifact once it has been created/updated by the distributor.')
	artifactTags: Common.Tags
	@description('Specifies whether the created image version is excluded from the latest version.')
	excludeFromLatest: bool
	@description('The ID of the Microsoft.Compute/galleries/images resource.')
	galleryImageId: string
	@description('Describes replication mode for distribution in Azure Compute Gallery.')
	replicationMode:
		| 'Full'
		| 'Shallow'
		| null
	@description('The name to be used for the associated RunOutput. Must be unique across distributors.')
	@minLength(1)
	@maxLength(64)
	runOutputName: string
	@description('The target regions for image version replication. The first region must match settings.location, and region names must be unique within each distributor.')
	@minLength(1)
	@validate(
		value =>
			Common.ContainsUniqueStrings(sys.map(
				value,
				region =>
					sys.toLower(region.name)
			)),
		'Target region names must be unique within each distributor, ignoring case.'
	)
	targetRegions: ImageTemplateDistributorSharedImageTargetRegion[]
	@description('Type of distribution.')
	type: 'SharedImage'
	@description('Describes how to generate new x.y.z version number for distribution.')
	versioning: DistributeVersioner
}

@description('Replication settings for a target region.')
@sealed()
type ImageTemplateDistributorSharedImageTargetRegion = {
	@description('The name of the target region.')
	@minLength(3)
	name: string
	@description('The number of replicas to create in the target region.')
	@minValue(1)
	replicaCount: int
	@description('The type of storage account to use in the target region.')
	storageAccountType:
		| 'Premium_LRS'
		| 'Standard_LRS'
		| 'Standard_ZRS'
		| null
}

/* TYPES - PipelineStep */

@description('A Linux customization or validation step.')
@discriminator('type')
type PipelineStep =
	| PipelineStepFile
	| PipelineStepShellFile
	| PipelineStepShellInline

@description('A step that copies a file to the VM.')
@sealed()
type PipelineStepFile = {
	@description('The destination file path.')
	destination: string
	@description('The step name.')
	@minLength(1)
	name: string
	@description('The SHA256 checksum of the source file.')
	sha256Checksum: string?
	@description('The source file URI.')
	@minLength(8)
	sourceUri: string
	@description('The step type.')
	type: 'File'
}

@description('A step that runs a shell script from a URI.')
@sealed()
type PipelineStepShellFile = {
	@description('The step name.')
	@minLength(1)
	name: string
	@description('The shell script URI.')
	@minLength(8)
	scriptUri: string
	@description('The SHA256 checksum of the script.')
	sha256Checksum: string?
	@description('The step type.')
	type: 'Shell.File'
}

@description('A step that runs inline shell commands.')
@sealed()
type PipelineStepShellInline = {
	@description('The inline shell commands.')
	@minLength(1)
	inline: string[]
	@description('The step name.')
	@minLength(1)
	name: string
	@description('The step type.')
	type: 'Shell.Inline'
}

/* TYPES - DistributeVersioner */

@description('Versioning settings for a shared image distributor.')
@discriminator('scheme')
@sealed()
type DistributeVersioner =
	| DistributeVersionerLatest
	| DistributeVersionerSource

@description('Versioning settings for the Latest scheme.')
@sealed()
type DistributeVersionerLatest = {
	@description('Major version for the generated version number.')
	@minValue(-1)
	major: int?
	@description('Version numbering scheme to be used.')
	scheme: 'Latest'
}

@description('Versioning settings for the Source scheme.')
@sealed()
type DistributeVersionerSource = {
	@description('Version numbering scheme to be used.')
	scheme: 'Source'
}

/* TYPES - ImageTemplateSource */

@description('The source image for the build.')
@discriminator('type')
@sealed()
type ImageTemplateSource =
	| ImageTemplateSourceManagedImage
	| ImageTemplateSourcePlatformImage
	| ImageTemplateSourceSharedImageVersion

@description('A managed image in the subscription.')
@sealed()
type ImageTemplateSourceManagedImage = {
	@description('The ID of the Microsoft.Compute/images resource.')
	imageId: string
	@description('The image source type.')
	type: 'ManagedImage'
}

@description('An Azure Marketplace platform image.')
@sealed()
type ImageTemplateSourcePlatformImage = {
	@description('The platform image offer.')
	offer: string?
	@description('The purchase plan for the platform image.')
	@sealed()
	planInfo: {
		@description('The purchase plan name.')
		planName: string
		@description('The purchase plan product.')
		planProduct: string
		@description('The purchase plan publisher.')
		planPublisher: string
	}?
	@description('The platform image publisher.')
	publisher: string?
	@description('The platform image SKU.')
	sku: string?
	@description('The image source type.')
	type: 'PlatformImage'
	@description('The platform image version. Use "latest" to resolve the version at build time.')
	version: string?
}

@description('An image version in Azure Compute Gallery.')
@sealed()
type ImageTemplateSourceSharedImageVersion = {
	@description('The ID of the Microsoft.Compute/galleries/images/versions resource.')
	imageVersionId: string
	@description('The image source type.')
	type: 'SharedImageVersion'
}

/* FUNCTIONS */

@description('Checks whether the platform image resolves to the latest version at build time.')
func IsLatestPlatformImage(
	source ImageTemplateSourcePlatformImage
) bool =>
	sys.toLower(source.?version ?? '') == 'latest'

@description('Checks whether the gallery source tracks the latest version of an image that is not a distribution target.')
func IsValidGalleryTriggerSource(
	source ImageTemplateSourceSharedImageVersion,
	distribute ImageTemplateDistributorSharedImage[]
) bool =>
	sys.endsWith(
		sys.toLower(source.imageVersionId),
		'/versions/latest'
	) && sys.empty(sys.filter(
		distribute,
		distributor =>
			sys.toLower('${distributor.galleryImageId}/versions/latest') == sys.toLower(source.imageVersionId)
	))

@description('Converts a pipeline step to an Image Builder customizer.')
func ToImageTemplateCustomizer(
	step PipelineStep
) resourceInput<'Microsoft.VirtualMachineImages/imageTemplates@2025-10-01'>.properties.customize[*] =>
	sys.shallowMerge([
		step
		{
			type: step.type == 'Shell.Inline' || step.type == 'Shell.File'
				? 'Shell'
				: step.type
		}
	])

@description('Converts a pipeline step to an Image Builder in-VM validator.')
func ToImageTemplateInVMValidator(
	step PipelineStep
) resourceInput<'Microsoft.VirtualMachineImages/imageTemplates@2025-10-01'>.properties.validate.inVMValidations[*] =>
	sys.shallowMerge([
		step
		{
			type: step.type == 'Shell.Inline' || step.type == 'Shell.File'
				? 'Shell'
				: step.type
		}
	])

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
	'''
When triggers is specified, source.type must be "PlatformImage" or "SharedImageVersion".
When triggers is specified and source.type is "PlatformImage", source.version must be "latest", ignoring case.
When triggers is specified and source.type is "SharedImageVersion", source.imageVersionId must end in "/versions/latest" and each galleryImageId must differ from the source image definition ID, ignoring case.
'''
)
param resources {
	triggers: [
		TriggerResource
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
	'The first targetRegions name must match settings.location for each distributor, ignoring case.'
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
		@description('The automatic build settings for template creation and updates.')
		autoRun: resourceInput<'Microsoft.VirtualMachineImages/imageTemplates@2025-10-01'>.properties.autoRun
		@description('Maximum duration to wait while building the image template in minutes.')
		@minValue(6)
		@maxValue(960)
		buildTimeoutInMinutes: int?
		@description('The customization steps.')
		customize: PipelineStep[]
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
		distribute: ImageTemplateDistributorSharedImage[]
		@description('Error handling options upon a build failure.')
		@sealed()
		errorHandling: {
			@description('The action on a customizer error.')
			onCustomizerError: OnErrorAction
			@description('The action on a validation error.')
			onValidationError: OnErrorAction
		}
		@description('Tags that will be applied to resources created by the service.')
		managedResourceTags: Common.Tags
		@description('Specifies optimization to be performed on the image.')
		optimize: resourceInput<'Microsoft.VirtualMachineImages/imageTemplates@2025-10-01'>.properties.optimize?
		@description('Specifies the properties used to describe the source image.')
		source: ImageTemplateSource
		@description('The ID of the Microsoft.Resources/resourceGroups resource.')
		stagingResourceGroup: string
		@description('Configuration options and validations to be performed on the resulting image.')
		@sealed()
		validate: {
			@description('Specifies whether distribution continues after validation failure.')
			continueDistributeOnFailure: bool
			@description('The validation steps performed in the virtual machine.')
			inVMValidations: PipelineStep[]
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
				@description('The ID of the Microsoft.Network/virtualNetworks/subnets resource.')
				containerInstanceSubnetId: string?
				@description('The size of the proxy VM.')
				proxyVmSize: string?
				@description('The ID of the Microsoft.Network/virtualNetworks/subnets resource.')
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
				ToImageTemplateCustomizer(item)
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
						ToImageTemplateInVMValidator(item)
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
