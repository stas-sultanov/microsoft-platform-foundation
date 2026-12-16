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
- The source image must use Linux; consumers must select a compatible source image.
- Images are distributed to Azure Compute Gallery.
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

/* TYPES - ImageCustomizer */

@description('A customization step.')
@discriminator('type')
type ImageCustomizer =
	| ImageCustomizerFile
	| ImageCustomizerShell

@description('A file customization or validation step.')
@sealed()
type ImageCustomizerFile = {
	@description('The destination file path.')
	destination: string?
	@description('The step name.')
	name: string?
	@description('The SHA256 checksum of the source file.')
	sha256Checksum: string?
	@description('The source file URI.')
	sourceUri: string?
	@description('The step type.')
	type: 'File'
}

@description('A shell customization or validation step.')
@sealed()
type ImageCustomizerShell = {
	@description('The inline shell commands.')
	inline: string[]?
	@description('The step name.')
	name: string?
	@description('The shell script URI.')
	scriptUri: string?
	@description('The SHA256 checksum of the script.')
	sha256Checksum: string?
	@description('The step type.')
	type: 'Shell'
}

/* TYPES - ImageValidator */

@description('A validation step.')
@discriminator('type')
type ImageValidator =
	| ImageCustomizerFile
	| ImageCustomizerShell

@description('Represents a shared image distributor in an image template.')
@sealed()
type ImageTemplateSharedImageDistributor = {
	@description('Tags that will be applied to the artifact once it has been created/updated by the distributor.')
	artifactTags: {
		@description('A tag to be applied to the artifact.')
		*: string
	}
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
	@description('The target regions where the distributed Image Version is going to be replicated to. Region names must be unique within each distributor, including the implicit primary region from settings.location.')
	targetRegions: {
		@description('The replication settings for the region where the resource is located.')
		@sealed()
		Default: {
			@description('The number of replicas to create in the target region.')
			@minValue(1)
			replicaCount: int?
			@description('The type of storage account to use in the target region.')
			storageAccountType: ImageTemplateSharedImageDistributorTargetRegionStorageAccountType
		}
		@description('The replication settings for all other target regions.')
		@sealed()
		*: {
			@description('The name of the target region.')
			name: string
			@description('The number of replicas to create in the target region.')
			@minValue(1)
			replicaCount: int?
			@description('The type of storage account to use in the target region.')
			storageAccountType: ImageTemplateSharedImageDistributorTargetRegionStorageAccountType
		}
	}
	@description('Type of distribution.')
	type: 'SharedImage'
	@description('Describes how to generate new x.y.z version number for distribution.')
	versioning: DistributeVersioner?
}

@description('The type of storage account to use in the target region.')
type ImageTemplateSharedImageDistributorTargetRegionStorageAccountType =
	| 'Premium_LRS'
	| 'Standard_LRS'
	| 'Standard_ZRS'
	| null

@description('The trigger child resource.')
@sealed()
type TriggerResource = {
	@description('The name.')
	name: string
	@description('The properties.')
	properties: resourceInput<'Microsoft.VirtualMachineImages/imageTemplates/triggers@2025-10-01'>.properties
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

@description('The child resources.')
@sealed()
param resources {
	triggers: TriggerResource[]
}?

@description('The resource settings.')
@sealed()
@validate(
	value =>
		sys.empty(sys.filter(
			value.properties.distribute,
			distributor =>
				!Common.ContainsUniqueStrings(sys.concat(
					[
						sys.toLower(value.location)
					],
					sys.map(
						sys.filter(
							sys.items(distributor.targetRegions),
							region =>
								region.key != 'Default'
						),
						region =>
							sys.toLower(region.value.?name ?? '')
					)
				))
		)),
	'Target region names must be unique within each distributor, including the primary region from settings.location.'
)
param settings {
	@description('The identity.')
	identity: Common.IdentityUserAssigned
	@description('The geo-location.')
	location: string
	@description('The name.')
	name: resourceInput<'Microsoft.VirtualMachineImages/imageTemplates@2025-10-01'>.name
	@description('The configurable properties.')
	@sealed()
	properties: {
		@description('Optional array of additional data disks to be added to the image.')
		additionalDataDisks: resourceInput<'Microsoft.VirtualMachineImages/imageTemplates@2025-10-01'>.properties.additionalDataDisks?
		@description('Specifies whether the image template build runs automatically on template creation or update.')
		autoRun: resourceInput<'Microsoft.VirtualMachineImages/imageTemplates@2025-10-01'>.properties.autoRun
		@description('Maximum duration to wait while building the image template in minutes.')
		buildTimeoutInMinutes: resourceInput<'Microsoft.VirtualMachineImages/imageTemplates@2025-10-01'>.properties.buildTimeoutInMinutes?
		@description('Specifies the properties used to describe the customization steps of the image.')
		@validate(
			value =>
				sys.empty(sys.filter(
					value ?? [],
					item =>
						item.type == 'Shell'
							? ((item.?inline != null) == (item.?scriptUri != null))
							: false
				)),
			'When type is "Shell", exactly one of inline or scriptUri must be specified.'
		)
		customize: ImageCustomizer[]?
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
		distribute: ImageTemplateSharedImageDistributor[]
		@description('Error handling options upon a build failure.')
		@sealed()
		errorHandling: {
			@description('The action on a customizer error.')
			onCustomizerError: OnErrorAction
			@description('The action on a validation error.')
			onValidationError: OnErrorAction
		}
		@description('Tags that will be applied to resources created by the service.')
		managedResourceTags: resourceInput<'Microsoft.VirtualMachineImages/imageTemplates@2025-10-01'>.properties.managedResourceTags
		@description('Specifies optimization to be performed on the image.')
		optimize: resourceInput<'Microsoft.VirtualMachineImages/imageTemplates@2025-10-01'>.properties.optimize?
		@description('Specifies the properties used to describe the source image.')
		source: resourceInput<'Microsoft.VirtualMachineImages/imageTemplates@2025-10-01'>.properties.source
		@description('The ID of the Microsoft.Resources/resourceGroups resource.')
		stagingResourceGroup: string
		@description('Configuration options and validations to be performed on the resulting image.')
		@sealed()
		validate: {
			@description('Specifies whether distribution continues after validation failure.')
			continueDistributeOnFailure: bool?
			@description('The validation steps performed in the virtual machine.')
			@validate(
				value =>
					sys.empty(sys.filter(
						value ?? [],
						item =>
							item.type == 'Shell'
								? ((item.?inline != null) == (item.?scriptUri != null))
								: false
					)),
				'When type is "Shell", exactly one of inline or scriptUri must be specified.'
			)
			inVMValidations: ImageValidator[]?
			@description('Specifies whether only the source image is validated.')
			sourceValidationOnly: bool?
		}?
		@description('Describes how the virtual machine is set up to build images.')
		@sealed()
		vmProfile: {
			@description('The OS disk size in GB.')
			@minValue(0)
			osDiskSizeGB: int?
			@description('The IDs of the user-assigned identities for the build and validation VMs.')
			userAssignedIdentities: string[]?
			@description('The size of the build and validation VMs.')
			vmSize: string?
			@description('The virtual network configuration.')
			@sealed()
			@validate(
				value =>
					value == null || value.?containerInstanceSubnetId == null || (value.?subnetId != null && value.?proxyVmSize == null),
				'When containerInstanceSubnetId is specified, subnetId must be specified. When containerInstanceSubnetId is specified, proxyVmSize must not be specified.'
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
	tags: resourceInput<'Microsoft.VirtualMachineImages/imageTemplates@2025-10-01'>.tags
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
		customize: settings.properties.?customize
		distribute: [
			for item in settings.properties.distribute: sys.shallowMerge([
				item
				{
					targetRegions: sys.concat(
						[
							{
								name: settings.location
								replicaCount: item.targetRegions.Default.?replicaCount
								storageAccountType: item.targetRegions.Default.?storageAccountType
							}
						],
						sys.map(
							sys.filter(
								sys.items(item.targetRegions),
								region =>
									region.key != 'Default'
							),
							region =>
								region.value
						)
					)
				}
			])
		]
		errorHandling: settings.properties.?errorHandling
		managedResourceTags: settings.properties.managedResourceTags
		optimize: settings.properties.?optimize
		source: settings.properties.source
		stagingResourceGroup: settings.properties.stagingResourceGroup
		validate: settings.properties.?validate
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
