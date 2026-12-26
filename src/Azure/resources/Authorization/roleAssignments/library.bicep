metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = 'Provides reusable types and functions for Microsoft.Authorization/roleAssignments resources.'
metadata kind = 'Library'

/* TYPES */

@description('The role assignment properties before resolving the role definition name to an ID.')
@export()
@sealed()
type PropertiesInput = {
	@description('The description.')
	description: string
	@description('The object ID of the principal.')
	principalId: string
	@description('The principal type.')
	principalType:
		| 'AgentServicePrincipal'
		| 'AgentUser'
		| 'Device'
		| 'ForeignGroup'
		| 'Group'
		| 'ServicePrincipal'
		| 'User'
		| null
	@description('The role definition name.')
	roleName: string
}

@description('The configuration of a Microsoft.Authorization/roleAssignments resource.')
@export()
@sealed()
type Resource = {
	@description('The name.')
	name: string
	@description('The properties.')
	properties: resourceInput<'Microsoft.Authorization/roleAssignments@2022-04-01'>.properties
}

@description('The input configuration of a Microsoft.Authorization/roleAssignments resource.')
@export()
@sealed()
type ResourceInput = {
	@description('The configurable properties.')
	properties: PropertiesInput
}

/* FUNCTIONS */

@description('Creates a role assignment for the specified scope.')
@export()
func Create(
	scopeId string,
	input ResourceInput
) Resource => {
	name: sys.guid(
		scopeId,
		input.properties.roleName,
		input.properties.principalId
	)
	properties: {
		description: input.properties.description
		principalId: input.properties.principalId
		principalType: input.properties.?principalType
		roleDefinitionId: az.roleDefinitions(input.properties.roleName).id
	}
}

@description('Creates role assignments for the specified scope.')
@export()
func CreateArray(
	scopeId string,
	inputs ResourceInput[]
) Resource[] =>
	sys.map(
		inputs,
		input =>
			Create(
				scopeId,
				input
			)
	)
