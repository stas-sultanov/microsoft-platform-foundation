metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = 'Provides reusable types and functions for Microsoft.VirtualMachineImages/imageTemplates resources.'
metadata kind = 'Library'

/* IMPORTS */

import * as Common from '../../library.bicep'

/* TYPES */

@description('Specifies the action to take on an error.')
@export()
type OnErrorAction =
	| 'abort'
	| 'cleanup'

/* TYPES - DistributeVersioner */

@description('Versioning settings for a shared image distributor.')
@discriminator('scheme')
@export()
@sealed()
type DistributeVersioner =
	| DistributeVersionerLatest
	| DistributeVersionerSource

@description('Versioning settings for the Latest scheme.')
@export()
@sealed()
type DistributeVersionerLatest = {
	@description('Major version for the generated version number.')
	@minValue(-1)
	major: int?
	@description('Version numbering scheme to be used.')
	scheme: 'Latest'
}

@description('Versioning settings for the Source scheme.')
@export()
@sealed()
type DistributeVersionerSource = {
	@description('Version numbering scheme to be used.')
	scheme: 'Source'
}

/* TYPES - ImageTemplateDistributor */

@description('Represents a shared image distributor in an image template.')
@export()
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
		'Target region names must be unique within each distributor.'
	)
	targetRegions: ImageTemplateDistributorSharedImageTargetRegion[]
	@description('Type of distribution.')
	type: 'SharedImage'
	@description('Describes how to generate new x.y.z version number for distribution.')
	versioning: DistributeVersioner
}

@description('Replication settings for a target region.')
@export()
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

@description('A pipeline step.')
@discriminator('type')
@export()
type PipelineStep =
	| PipelineStepFile
	| PipelineStepShellFile
	| PipelineStepShellInline

@description('A copy file step.')
@export()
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

@description('An execute shell script file step.')
@export()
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

@description('An execute shell inline step.')
@export()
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

/* FUNCTIONS */

@description('Converts a pipeline step to an Image Builder customizer.')
@export()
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
@export()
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
