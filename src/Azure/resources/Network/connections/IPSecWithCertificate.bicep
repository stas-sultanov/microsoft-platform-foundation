metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.Network/connections resource for a site-to-site IPsec connection with certificate authentication.

Decisions:
- Use certificate authentication exclusively.
- Connect an existing virtual network gateway to an existing local network gateway using IKEv2.
- Require exactly one custom IPsec policy with 256-bit encryption and perfect forward secrecy.
- Allow BGP routing.
- Reference ingress and egress NAT rules independently by ID.
- Allow custom traffic selectors independently of policy-based selector mode.
- Allow a custom dead peer detection timeout.
'''
metadata kind = 'ResourceSpec'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../Authorization/roleAssignments/library.bicep'

import * as Common from '../../library.bicep'

import * as InsightsDiagnosticSettings from '../../Insights/diagnosticSettings/library.bicep'

import * as NetworkConnections from 'library.bicep'

/* TYPES */

@description('The settings for an IPsec connection using certificate authentication.')
@sealed()
type ConnectionProperties = {
	@description('Certificate authentication settings for the connection.')
	certificateAuthentication: resourceInput<'Microsoft.Network/connections@2026-05-01'>.properties.certificateAuthentication
	@description('The dead peer detection timeout in seconds.')
	@minValue(9)
	@maxValue(3600)
	dpdTimeoutSeconds: int?
	@description('The egress NAT rules.')
	egressNatRules: Common.ReferenceById[]?
	@description('Specifies whether BGP is enabled for this connection.')
	enableBgp: bool?
	@description('The ingress NAT rules.')
	ingressNatRules: Common.ReferenceById[]?
	@description('Custom IPsec policies. Azure supports at most one policy per connection.')
	@minLength(1)
	@maxLength(1)
	@validate(
		value =>
			sys.length(sys.filter(
				value,
				policy =>
					(policy.ipsecEncryption == 'GCMAES256') != (policy.ipsecIntegrity == 'GCMAES256')
			)) == 0,
		'When either IPsec encryption or integrity uses "GCMAES256", both must use "GCMAES256".'
	)
	ipsecPolicies: NetworkConnections.IPSecPolicy[]
	@description('The reference to the Microsoft.Network/localNetworkGateways resource.')
	localNetworkGateway2: Common.ReferenceById
	@description('The custom traffic selector policies, configured independently of usePolicyBasedTrafficSelectors.')
	trafficSelectorPolicies: resourceInput<'Microsoft.Network/connections@2026-05-01'>.properties.trafficSelectorPolicies?
	@description('Specifies whether policy-based traffic selectors are enabled for this connection.')
	usePolicyBasedTrafficSelectors: bool?
	@description('The reference to the primary Microsoft.Network/virtualNetworkGateways resource.')
	virtualNetworkGateway1: Common.ReferenceById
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
		diagnosticSettings: InsightsDiagnosticSettings.Resource[]
	}
}

@description('The resource settings.')
@sealed()
param settings {
	@description('The geo-location.')
	location: string
	@description('The name.')
	@minLength(1)
	@maxLength(80)
	name: string
	@description('The configurable properties.')
	properties: ConnectionProperties
	@description('The tags.')
	tags: Common.Tags
}

/* RESOURCES */

resource Network_connections_ 'Microsoft.Network/connections@2026-05-01' = {
	location: settings.location
	name: settings.name
	properties: {
		authenticationType: 'Certificate'
		certificateAuthentication: settings.properties.certificateAuthentication
		connectionProtocol: 'IKEv2'
		connectionType: 'IPsec'
		dpdTimeoutSeconds: settings.properties.?dpdTimeoutSeconds
		egressNatRules: settings.properties.?egressNatRules
		enableBgp: settings.properties.?enableBgp
		ingressNatRules: settings.properties.?ingressNatRules
		ipsecPolicies: settings.properties.ipsecPolicies
		localNetworkGateway2: {
			id: settings.properties.localNetworkGateway2.id
			properties: {}
		}
		trafficSelectorPolicies: settings.properties.?trafficSelectorPolicies
		usePolicyBasedTrafficSelectors: settings.properties.?usePolicyBasedTrafficSelectors
		virtualNetworkGateway1: {
			id: settings.properties.virtualNetworkGateway1.id
			properties: {}
		}
	}
	tags: settings.tags
}

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		Network_connections_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: Network_connections_
	}
]

#disable-next-line use-recent-api-versions // The preview version is required for logAnalyticsDestinationType.
resource Insights_diagnosticSettings_ 'Microsoft.Insights/diagnosticSettings@2021-05-01-preview' = [
	for item in extensions.Insights.diagnosticSettings: {
		name: item.name
		properties: item.properties
		scope: Network_connections_
	}
]
