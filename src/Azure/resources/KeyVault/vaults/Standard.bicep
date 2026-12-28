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
- Use the Standard SKU.
- Use Azure RBAC for data-plane authorization.
- Use the deployment tenant.
- Require an explicit retention period only when soft delete is enabled.
- Reject purge protection when soft delete is disabled.
'''
metadata kind = 'ResourceSpec'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../Authorization/roleAssignments/library.bicep'

import * as Common from '../../library.bicep'

import * as InsightsDataCollectionRuleAssociations from '../../Insights/dataCollectionRuleAssociations/library.bicep'

import * as InsightsDiagnosticSettings from '../../Insights/diagnosticSettings/library.bicep'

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
		dataCollectionRuleAssociations: InsightsDataCollectionRuleAssociations.Resource[]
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
	name: string
	@description('The configurable properties.')
	@sealed()
	@validate(
		value =>
			value.enableSoftDelete
				? value.?softDeleteRetentionInDays != null
				: value.?softDeleteRetentionInDays == null && !value.enablePurgeProtection,
		'''
When enableSoftDelete is true, softDeleteRetentionInDays must be specified.
When enableSoftDelete is false, softDeleteRetentionInDays must not be specified and enablePurgeProtection must be false.
'''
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
			@maxLength(1000)
			ipRules: resourceInput<'Microsoft.KeyVault/vaults@2026-05-15'>.properties.networkAcls.ipRules?
			@description('The list of virtual network rules.')
			@maxLength(200)
			virtualNetworkRules: resourceInput<'Microsoft.KeyVault/vaults@2026-05-15'>.properties.networkAcls.virtualNetworkRules?
		}
		@description('The network access mode.')
		publicNetworkAccess: Common.DataPlanePublicNetworkAccess
		@description('The number of days to retain deleted data. Required when enableSoftDelete is true and prohibited otherwise.')
		@maxValue(90)
		@minValue(7)
		softDeleteRetentionInDays: int?
	}
	@description('The tags.')
	tags: Common.Tags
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

resource Insights_dataCollectionRuleAssociations_ 'Microsoft.Insights/dataCollectionRuleAssociations@2024-03-11' = [
	for item in extensions.Insights.dataCollectionRuleAssociations: {
		name: item.name
		properties: item.properties
		scope: KeyVault_vaults_
	}
]

#disable-next-line use-recent-api-versions // The preview version is required for logAnalyticsDestinationType.
resource Insights_diagnosticSettings_ 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = [
	for item in extensions.Insights.diagnosticSettings: {
		name: item.name
		properties: item.properties
		scope: KeyVault_vaults_
	}
]
