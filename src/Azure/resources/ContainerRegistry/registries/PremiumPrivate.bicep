metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.ContainerRegistry/registries resource for private container images and artifacts.

Decisions:
- Use the Premium SKU.
- Use the Azure RBAC mode that supports repository-level ABAC conditions.
- Require an explicit choice of endpoint protocol.
- Require independent settings for dedicated data endpoints and regional endpoints.
- Require an explicit quarantine policy.
- Require a retention policy for untagged manifests with an optional retention period.
- Provision geo-replicas separately from the registry.
'''
metadata kind = 'ResourceSpec'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../Authorization/roleAssignments/library.bicep'

import * as Common from '../../library.bicep'

import * as InsightsDiagnosticSetting from '../../Insights/diagnosticSettings/library.bicep'

/* TYPES */

@description('An IP network rule.')
@sealed()
type IpRule = {
	@description('The rule action.')
	action: 'Allow'
	@description('The IPv4 address or CIDR range.')
	value: string
}

@description('The policy status.')
type PolicyStatus =
	| 'disabled'
	| 'enabled'

@description('A virtual network rule.')
@sealed()
type VirtualNetworkRule = {
	@description('The rule action.')
	action: 'Allow'
	@description('The ID of the Microsoft.Network/virtualNetworks/subnets resource.')
	virtualNetworkSubnetResourceId: string
}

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
		diagnosticSettings: InsightsDiagnosticSetting.Resource[]
	}
}

@description('The resource settings.')
@sealed()
param settings {
	@description('The identity.')
	identity: Common.Identity
	@description('The geo-location.')
	location: string
	@description('The name.')
	@minLength(5)
	@maxLength(50)
	name: string
	@description('The configurable properties.')
	@sealed()
	@validate(
		value =>
			(value.endpointProtocol != 'IPv4AndIPv6' || value.dataEndpointEnabled) && (value.policies.exportPolicy.status != 'disabled' || value.publicNetworkAccess == 'Disabled'),
		'When endpointProtocol is "IPv4AndIPv6", dataEndpointEnabled must be true.\r\nWhen policies.exportPolicy.status is "disabled", publicNetworkAccess must be "Disabled".'
	)
	properties: {
		@description('Specifies whether dedicated data endpoints are enabled.')
		dataEndpointEnabled: bool
		@description('The endpoint protocol.\r\nThe value "IPv4AndIPv6" is available only when dataEndpointEnabled is true. ACR Tasks are not supported when the value is "IPv4AndIPv6".')
		endpointProtocol:
			| 'IPv4'
			| 'IPv4AndIPv6'
		@description('Specifies whether Tasks are allowed to bypass the network rules.')
		networkRuleBypassAllowedForTasks: bool
		@description('Specifies whether trusted Azure services may bypass registry network rules.')
		networkRuleBypassOptions:
			| 'AzureServices'
			| 'None'
		@description('The network rule set.')
		@sealed()
		networkRuleSet: {
			@description('The action when no network rule matches.')
			defaultAction:
				| 'Allow'
				| 'Deny'
			@description('The IP network rules.')
			@maxLength(200)
			ipRules: IpRule[]?
			@description('The virtual network rules.')
			@maxLength(100)
			virtualNetworkRules: VirtualNetworkRule[]?
		}
		@description('The policies.')
		@sealed()
		policies: {
			@description('The policy for accepting Microsoft Entra tokens scoped to Azure Resource Manager in addition to those scoped to Azure Container Registry. Azure Web Apps and Azure Container Apps using managed identity require ARM-scoped tokens for image pulls.')
			@sealed()
			azureADAuthenticationAsArmPolicy: {
				@description('The status. When disabled, the registry accepts only ACR-scoped Microsoft Entra tokens.')
				status: PolicyStatus
			}
			@description('The export policy.\r\nThe status "disabled" is available only when publicNetworkAccess is "Disabled".')
			@sealed()
			exportPolicy: {
				@description('The status.')
				status: PolicyStatus
			}
			@description('The quarantine policy.')
			@sealed()
			quarantinePolicy: {
				@description('The status.')
				status: PolicyStatus
			}
			@description('The retention policy.')
			@sealed()
			retentionPolicy: {
				@description('The retention period in days.')
				@maxValue(365)
				@minValue(0)
				days: int?
				@description('The status.')
				status: PolicyStatus
			}
		}
		@description('The network access mode.')
		publicNetworkAccess: Common.DataPlanePublicNetworkAccessWithoutPerimeter
		@description('The regional endpoints setting.')
		regionalEndpoints: Common.DisabledEnabledState
	}
	@description('The tags.')
	tags: Common.Tags
}

/* RESOURCES */

resource ContainerRegistry_registries_ 'Microsoft.ContainerRegistry/registries@2026-11-01' = {
	identity: settings.identity
	location: settings.location
	name: settings.name
	properties: {
		adminUserEnabled: false
		anonymousPullEnabled: false
		dataEndpointEnabled: settings.properties.dataEndpointEnabled
		endpointProtocol: settings.properties.endpointProtocol
		networkRuleBypassAllowedForTasks: settings.properties.networkRuleBypassAllowedForTasks
		networkRuleBypassOptions: settings.properties.networkRuleBypassOptions
		networkRuleSet: settings.properties.networkRuleSet
		policies: settings.properties.policies
		publicNetworkAccess: settings.properties.publicNetworkAccess
		regionalEndpoints: settings.properties.regionalEndpoints
		roleAssignmentMode: 'AbacRepositoryPermissions'
	}
	sku: {
		name: 'Premium'
	}
	tags: settings.tags
}

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		ContainerRegistry_registries_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: ContainerRegistry_registries_
	}
]

#disable-next-line use-recent-api-versions // The preview version is required for logAnalyticsDestinationType.
resource Insights_diagnosticSettings_ 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = [
	for item in extensions.Insights.diagnosticSettings: {
		name: item.name
		properties: item.properties
		scope: ContainerRegistry_registries_
	}
]
