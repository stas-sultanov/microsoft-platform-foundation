metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = 'Provisions a Microsoft.Compute/galleries/applications resource.'
metadata kind = 'Resource'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as Common from '../../../library.bicep'

/* TYPES */

@description('A gallery application custom action.')
@sealed()
type CustomAction = {
	@description('The custom action description.')
	description: string?
	@description('The custom action name.')
	name: string
	@description('The custom action parameters.')
	parameters: CustomActionParameter[]?
	@description('The script to execute.')
	script: string
}

@description('A gallery application custom action parameter.')
@sealed()
type CustomActionParameter = {
	@description('The parameter default value.')
	defaultValue: string?
	@description('The parameter description.')
	description: string?
	@description('The parameter name.')
	name: string
	@description('Specifies whether the parameter is required.')
	required: bool?
	@description('The parameter type.')
	type:
		| 'ConfigurationDataBlob'
		| 'LogOutputBlob'
		| 'String'
		| null
}

/* PARAMETERS */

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
	@maxLength(80)
	@minLength(1)
	name: string
	@description('The configurable properties.')
	@sealed()
	properties: {
		@description('The custom actions.')
		@validate(
			value => Common.ContainsUniqueStrings(sys.map(value ?? [], item => item.name)),
			'customActions names must be unique within the application.'
		)
		customActions: CustomAction[]?
		@description('The application description.')
		description: string?
		@description('The end-of-life date.')
		endOfLifeDate: string?
		@description('The end-user license agreement.')
		eula: string?
		@description('The privacy statement URI.')
		privacyStatementUri: string?
		@description('The release notes URI.')
		releaseNoteUri: string?
		@description('The supported operating system type.')
		supportedOSType:
			| 'Linux'
			| 'Windows'
	}
	@description('The tags.')
	tags: resourceInput<'Microsoft.Compute/galleries/applications@2026-03-03'>.tags
}

/* EXISTING RESOURCES */

resource Compute_galleries_ 'Microsoft.Compute/galleries@2026-03-03' existing = {
	name: parentName
}

/* RESOURCES */

resource Compute_galleries_applications_ 'Microsoft.Compute/galleries/applications@2026-03-03' = {
	location: settings.location
	name: settings.name
	parent: Compute_galleries_
	properties: settings.properties
	tags: settings.tags
}
