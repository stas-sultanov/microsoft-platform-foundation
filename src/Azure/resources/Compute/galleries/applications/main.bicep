metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.Compute/galleries/applications resource.

Decisions:
- Define the application separately from its versions.
- Require an application description and target operating system.
- Allow custom actions with names unique within the application.
- Require each action parameter to describe its purpose and state whether it is mandatory.
- Allow default values only for string parameters.
'''
metadata kind = 'Resource'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../../Authorization/roleAssignments/library.bicep'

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
@discriminator('type')
type CustomActionParameter =
	| CustomActionParameterConfigurationDataBlob
	| CustomActionParameterLogOutputBlob
	| CustomActionParameterString

@description('A custom action parameter for a configuration data blob.')
@sealed()
type CustomActionParameterConfigurationDataBlob = {
	@description('The description.')
	description: string
	@description('The name.')
	name: string
	@description('Specifies whether the parameter is required.')
	required: bool
	@description('The type.')
	type: 'ConfigurationDataBlob'
}

@description('A custom action parameter for a log output blob.')
@sealed()
type CustomActionParameterLogOutputBlob = {
	@description('The description.')
	description: string
	@description('The name.')
	name: string
	@description('Specifies whether the parameter is required.')
	required: bool
	@description('The type.')
	type: 'LogOutputBlob'
}

@description('A custom action parameter for a string.')
@sealed()
type CustomActionParameterString = {
	@description('The default value.')
	defaultValue: string?
	@description('The description.')
	description: string
	@description('The name.')
	name: string
	@description('Specifies whether the parameter is required.')
	required: bool
	@description('The parameter type.')
	type: 'String'
}

/* PARAMETERS */

@description('The extension settings.')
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
	@maxLength(80)
	@minLength(1)
	name: string
	@description('The configurable properties.')
	@sealed()
	properties: {
		@description('The custom actions.')
		@validate(
			value =>
				Common.ContainsUniqueStrings(sys.map(
					value ?? [],
					item =>
						item.name
				)),
			'customActions names must be unique within the application.'
		)
		customActions: CustomAction[]?
		@description('The application description.')
		description: string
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
	tags: Common.Tags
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

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		Compute_galleries_applications_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: Compute_galleries_applications_
	}
]
