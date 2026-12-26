metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.ContainerRegistry/registries/replications resource.

Decisions:
- Require an explicit choice to enable or disable routing from the global registry endpoint to this replica.
'''
metadata kind = 'Resource'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as Common from '../../../library.bicep'

/* PARAMETERS */

@description('The name of the parent Microsoft.ContainerRegistry/registries resource.')
@minLength(5)
@maxLength(50)
param parentName string

@description('The resource settings.')
@sealed()
param settings {
	@description('The geo-location.')
	location: string
	@description('The name.')
	@minLength(5)
	@maxLength(50)
	name: string
	@description('The configurable properties.')
	@sealed()
	properties: {
		@description('Specifies whether the global registry endpoint routes traffic to this replication.')
		regionEndpointEnabled: bool
	}
	@description('The tags.')
	tags: Common.Tags
}

/* EXISTING RESOURCES */

resource ContainerRegistry_registries_ 'Microsoft.ContainerRegistry/registries@2026-11-01' existing = {
	name: parentName
}

/* RESOURCES */

resource ContainerRegistry_registries_replications_ 'Microsoft.ContainerRegistry/registries/replications@2026-11-01' = {
	location: settings.location
	name: settings.name
	parent: ContainerRegistry_registries_
	properties: settings.properties
	tags: settings.tags
}
