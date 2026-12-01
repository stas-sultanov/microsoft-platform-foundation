metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions Microsoft.AppConfiguration/configurationStores/keyValues resources for an App Configuration store.

Decisions:
- Key-value values are available through the App Configuration management API; use Key Vault references for secrets.
'''

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AppConfigurationConfigurationStores from '../../../../library/AppConfiguration/configurationStores.bicep'

/* PARAMETERS */

@description('The name of the parent Microsoft.AppConfiguration/configurationStores resource.')
param parentName resourceInput<'Microsoft.AppConfiguration/configurationStores@2025-08-01-preview'>.name

@description('The child resources.')
@sealed()
@secure()
param resources {
	keyValues: AppConfigurationConfigurationStores.KeyValueResource[]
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
