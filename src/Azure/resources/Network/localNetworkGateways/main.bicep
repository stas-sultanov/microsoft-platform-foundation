metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.Network/localNetworkGateways resource.

Decisions:
- Select the routing method and gateway address type together.
- Identify the remote gateway by either IP address or FQDN.
- Require local address prefixes for static routing and make them optional for BGP.
- Require the peer ASN and peering address for BGP.
'''
metadata kind = 'Resource'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../Authorization/roleAssignments/library.bicep'

import * as Common from '../../library.bicep'

/* TYPES */

@description('The BGP speaker settings for the local network gateway.')
@sealed()
type BgpSettings = {
	@description('The autonomous system number of the on-premises BGP speaker. Azure VPN Gateway FAQ reserved ASNs are not allowed. Must differ from the connected Azure VPN gateway ASN.')
	@minValue(1)
	@maxValue(4294967294)
	@validate(
		value =>
			!sys.contains(
				[
					8074
					8075
					12076
					23456
					65515
					65517
					65518
					65519
					65520
					429496729
				],
				value
			) && (value < 64496 || value > 64511) && (value < 65535 || value > 65551),
		'The ASN must not be reserved by Azure or IANA according to the Azure VPN Gateway FAQ: 8074, 8075, 12076, 23456, 64496-64511, 65515, 65517-65520, 65535-65551, or 429496729.'
	)
	asn: int
	@description('The BGP peering address and identifier of the BGP speaker.')
	@minLength(1)
	bgpPeeringAddress: string
	@description('The weight added to routes learned from the BGP speaker.')
	peerWeight: int?
}

@description('The address space of the local network site.')
@sealed()
type LocalNetworkAddressSpace = {
	@description('The address prefixes in CIDR notation.')
	@minLength(1)
	addressPrefixes: string[]
}

/* TYPES - PropertiesInput */

@description('The local network gateway properties for one of the supported BGP and endpoint configurations.')
@discriminator('configuration')
@sealed()
type PropertiesInput =
	| PropertiesInputBgpWithFqdn
	| PropertiesInputBgpWithIp
	| PropertiesInputStaticWithFqdn
	| PropertiesInputStaticWithIp

@description('A local network gateway using BGP and an FQDN endpoint.')
@sealed()
type PropertiesInputBgpWithFqdn = {
	@description('The selected BGP and endpoint configuration.')
	configuration: 'BgpWithFqdn'
	@description('The local network gateway BGP speaker settings.')
	bgpSettings: BgpSettings
	@description('The FQDN of the local network gateway.')
	@minLength(1)
	fqdn: string
	@description('The address space of the local network site.')
	localNetworkAddressSpace: LocalNetworkAddressSpace?
}

@description('A local network gateway using BGP and an IP address endpoint.')
@sealed()
type PropertiesInputBgpWithIp = {
	@description('The selected BGP and endpoint configuration.')
	configuration: 'BgpWithIp'
	@description('The local network gateway BGP speaker settings.')
	bgpSettings: BgpSettings
	@description('The IP address of the local network gateway.')
	@minLength(1)
	gatewayIpAddress: string
	@description('The address space of the local network site.')
	localNetworkAddressSpace: LocalNetworkAddressSpace?
}

@description('A local network gateway using static routing and an FQDN endpoint.')
@sealed()
type PropertiesInputStaticWithFqdn = {
	@description('The selected BGP and endpoint configuration.')
	configuration: 'StaticWithFqdn'
	@description('The FQDN of the local network gateway.')
	@minLength(1)
	fqdn: string
	@description('The address space of the local network site.')
	localNetworkAddressSpace: LocalNetworkAddressSpace
}

@description('A local network gateway using static routing and an IP address endpoint.')
@sealed()
type PropertiesInputStaticWithIp = {
	@description('The selected BGP and endpoint configuration.')
	configuration: 'StaticWithIp'
	@description('The IP address of the local network gateway.')
	@minLength(1)
	gatewayIpAddress: string
	@description('The address space of the local network site.')
	localNetworkAddressSpace: LocalNetworkAddressSpace
}

/* FUNCTIONS */

@description('Creates local network gateway properties without the configuration discriminator.')
func CreateProperties(
	input resourceInput<'Microsoft.Network/localNetworkGateways@2026-05-01'>.properties
) resourceInput<'Microsoft.Network/localNetworkGateways@2026-05-01'>.properties => {
	bgpSettings: input.?bgpSettings
	fqdn: input.?fqdn
	gatewayIpAddress: input.?gatewayIpAddress
	localNetworkAddressSpace: input.?localNetworkAddressSpace
}

/* PARAMETERS */

@description('The extensions settings.')
@sealed()
param extensions {
	@sealed()
	Authorization: {
		roleAssignments: AuthorizationRoleAssignments.ResourceInput[]
	}?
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
	properties: PropertiesInput
	@description('The tags.')
	tags: Common.Tags
}

/* RESOURCES */

resource Network_localNetworkGateways_ 'Microsoft.Network/localNetworkGateways@2026-05-01' = {
	location: settings.location
	name: settings.name
	properties: CreateProperties(settings.properties)
	tags: settings.tags
}

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		Network_localNetworkGateways_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: Network_localNetworkGateways_
	}
]
