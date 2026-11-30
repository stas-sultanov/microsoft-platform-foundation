metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.KeyVault/vaults resource for standard-tier key management.

Decisions:
- Uses the Standard SKU, which supports software-protected keys.
'''

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../../library/Authorization/roleAssignments.bicep'

import * as InsightsDiagnosticSettings from '../../../library/Insights/diagnosticSettings.bicep'

/* PARAMETERS */

@description('The extensions settings.')
@sealed()
param extensions {
	@sealed()
	Authorization: {
		roleAssignments: AuthorizationRoleAssignments.ResourceInput[]
	}?
	@sealed()
	Insights: {
		diagnosticSettings: InsightsDiagnosticSettings.Resource[]
	}
}

@description('The resource settings.')
@sealed()
param settings {
	@description('The geo-location.')
	location: string
	@description('The name.')
	@minLength(3)
	@maxLength(24)
	@validate(
		value =>
			sys.length(value) == 0
				? false
				: sys.contains(
						'abcdefghijklmnopqrstuvwxyz',
						sys.toLower(sys.substring(
							value,
							0,
							1
						))
					) && !sys.endsWith(
						value,
						'-'
					) && !sys.contains(
						value,
						'--'
					) && sys.empty(sys.filter(
						sys.range(
							0,
							sys.length(value)
						),
						index =>
							!sys.contains(
								'abcdefghijklmnopqrstuvwxyz0123456789-',
								sys.toLower(sys.substring(
									value,
									index,
									1
								))
							)
					)),
		'name must start with a letter, end with a letter or digit, contain only letters, digits, or hyphens, and not contain consecutive hyphens.'
	)
	name: string
	@description('The configurable properties.')
	@sealed()
	@validate(
		value =>
			value.enableSoftDelete || (!value.enablePurgeProtection && value.?softDeleteRetentionInDays == null),
		'When enablePurgeProtection is true or softDeleteRetentionInDays is specified, enableSoftDelete must be true.'
	)
	properties: {
		@description('Specifies whether Azure Virtual Machines are permitted to retrieve certificates stored as secrets from the key vault.')
		enabledForDeployment: bool
		@description('Specifies whether Azure Resource Manager is permitted to retrieve secrets from the key vault.')
		enabledForTemplateDeployment: bool
		@description('Specifies whether purge protection is enabled for this vault.')
		enablePurgeProtection: bool
		@description('Specifies whether soft delete is enabled for this key vault.')
		enableSoftDelete: bool
		@description('Rules governing the accessibility of the key vault from specific network locations.')
		@sealed()
		networkAcls: {
			@description('Specifies which traffic can bypass network rules.')
			bypass:
				| 'AzureServices'
				| 'None'
			@description('The default action when no rule from ipRules and from virtualNetworkRules match.')
			defaultAction:
				| 'Allow'
				| 'Deny'
			@description('The list of IP address rules.')
			ipRules: resourceInput<'Microsoft.KeyVault/vaults@2026-05-15'>.properties.networkAcls.ipRules?
			@description('The list of virtual network rules.')
			virtualNetworkRules: resourceInput<'Microsoft.KeyVault/vaults@2026-05-15'>.properties.networkAcls.virtualNetworkRules?
		}
		@description('The network access mode.')
		publicNetworkAccess:
			| 'Enabled'
			| 'Disabled'
			| 'SecuredByPerimeter'
		@description('The soft deleted data retention days.')
		@maxValue(90)
		@minValue(7)
		softDeleteRetentionInDays: int?
	}
	@description('The tags.')
	tags: resourceInput<'Microsoft.KeyVault/vaults@2026-05-15'>.tags
}

/* RESOURCES */

resource KeyVault_vaults_ 'Microsoft.KeyVault/vaults@2026-05-15' = {
	location: settings.location
	name: settings.name
	properties: {
		enabledForDeployment: settings.properties.enabledForDeployment
		enabledForTemplateDeployment: settings.properties.enabledForTemplateDeployment
		enablePurgeProtection: settings.properties.enableSoftDelete && settings.properties.enablePurgeProtection
			? true
			: null
		enableRbacAuthorization: true
		enableSoftDelete: settings.properties.enableSoftDelete
		networkAcls: settings.properties.networkAcls
		publicNetworkAccess: settings.properties.publicNetworkAccess
		sku: {
			family: 'A'
			name: 'standard'
		}
		softDeleteRetentionInDays: settings.properties.?softDeleteRetentionInDays
		tenantId: az.tenant().tenantId
	}
	tags: settings.tags
}

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		KeyVault_vaults_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: KeyVault_vaults_
	}
]

#disable-next-line use-recent-api-versions // logAnalyticsDestinationType is available only in the preview API.
resource Insights_diagnosticSettings_ 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = [
	for item in extensions.Insights.diagnosticSettings: {
		name: item.name
		properties: item.properties
		scope: KeyVault_vaults_
	}
]
