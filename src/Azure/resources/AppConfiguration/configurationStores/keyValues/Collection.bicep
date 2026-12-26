metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = 'Provisions a collection of Microsoft.AppConfiguration/configurationStores/keyValues resources.'
metadata kind = 'ResourceChildCollection'

/* SCOPE */

targetScope = 'resourceGroup'

/* TYPES */

@description('The configuration of a Microsoft.AppConfiguration/configurationStores/keyValues resource.')
@sealed()
type Resource = {
	@description('The name.')
	name: string
	@description('The properties.')
	properties: resourceInput<'Microsoft.AppConfiguration/configurationStores/keyValues@2024-06-01'>.properties
}

/* PARAMETERS */

@description('The name of the parent Microsoft.AppConfiguration/configurationStores resource.')
@minLength(5)
@maxLength(50)
param parentName string

@description('The child resources.')
@sealed()
@secure()
param resources {
	keyValues: Resource[]
}

/* EXISTING RESOURCES */

#disable-next-line use-recent-api-versions // The preview version is required for properties.telemetry.
resource AppConfiguration_configurationStores_ 'Microsoft.AppConfiguration/configurationStores@2025-08-01-preview' existing = {
	name: parentName
}

/* RESOURCES */

resource AppConfiguration_configurationStores_keyValues_ 'Microsoft.AppConfiguration/configurationStores/keyValues@2024-06-01' = [
	for item in resources.keyValues: {
		name: item.name
		parent: AppConfiguration_configurationStores_
		properties: item.properties
	}
]
