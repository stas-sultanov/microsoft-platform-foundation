metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = 'Provides common reusable types and functions across Bicep modules.'
metadata kind = 'Library'

/* TYPES */

/* TYPES - DATA PLANE PUBLIC NETWORK ACCESS */

@description('The public network access mode for data-plane traffic.')
@export()
type DataPlanePublicNetworkAccess =
	| DataPlanePublicNetworkAccessWithoutPerimeter
	| 'SecuredByPerimeter'

@description('The public network access mode for data-plane traffic when network security perimeters are not supported.')
@export()
type DataPlanePublicNetworkAccessWithoutPerimeter =
	| 'Disabled'
	| 'Enabled'

/* TYPES - DISABLED ENABLED STATE */

@description('The enabled or disabled state.')
@export()
type DisabledEnabledState =
	| 'Disabled'
	| 'Enabled'

/* TYPES - IDENTITY */

@description('The managed identity configuration.')
@discriminator('type')
@export()
type Identity =
	| IdentityNone
	| IdentitySystemAndUserAssigned
	| IdentitySystemAssigned
	| IdentityUserAssigned

@description('A resource without a managed identity.')
@export()
@sealed()
type IdentityNone = {
	@description('The type.')
	type: 'None'
}

@description('A system-assigned and user-assigned managed identity configuration.')
@export()
@sealed()
type IdentitySystemAndUserAssigned = {
	@description('The type.')
	type: 'SystemAssigned, UserAssigned'
	@description('The user-assigned identities.')
	userAssignedIdentities: {
		@description('A user-assigned identity entry keyed by its resource ID.')
		*: UserAssignedIdentityEntry
	}
}

@description('A system-assigned managed identity configuration.')
@export()
@sealed()
type IdentitySystemAssigned = {
	@description('The type.')
	type: 'SystemAssigned'
}

@description('A user-assigned managed identity configuration.')
@export()
@sealed()
type IdentityUserAssigned = {
	@description('The type.')
	type: 'UserAssigned'
	@description('The user-assigned identities.')
	@validate(
		value =>
			!sys.empty(sys.items(value)),
		'userAssignedIdentities must be nonempty.'
	)
	userAssignedIdentities: {
		@description('A user-assigned identity entry keyed by its resource ID.')
		*: UserAssignedIdentityEntry
	}
}

@description('A user-assigned identity entry.')
@sealed()
type UserAssignedIdentityEntry = {}

/* TYPES - REFERENCE */

@description('A resource reference by ID.')
@export()
@sealed()
type ReferenceById = {
	@description('The resource ID.')
	id: string
}

@description('A resource reference within the current deployment scope.')
@export()
@sealed()
type ReferenceByName = {
	@description('The resource name.')
	name: string
}

@description('A resource reference with explicit scope information.')
@export()
@sealed()
type ReferenceByNameAndScope = {
	@description('The resource name.')
	name: string
	@description('The resource scope.')
	scope: ResourceGroupScope
}

@description('A resource group scope reference.')
@export()
@sealed()
type ResourceGroupScope = {
	@description('The resource group name.')
	resourceGroupName: string
	@description('The subscription id.')
	subscriptionId: string?
}

/* TYPES - TAGS */

@description('Tags to be applied to the resource.')
@export()
type Tags = {
	@description('A tag to be applied to the resource.')
	*: string
}

/* FUNCTIONS */

@description('Determines whether all values in a string collection are unique, using case-sensitive comparison.')
@export()
func ContainsUniqueStrings(
	values string[]
) bool =>
	sys.length(values) < 2 || sys.length(sys.distinct(values)) == sys.length(values)
