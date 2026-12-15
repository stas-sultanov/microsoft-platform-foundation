metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = 'Provides reusable types and functions for Microsoft.Network/privateEndpoints resources.'
metadata kind = 'Library'

/* IMPORTS */

import * as Common from '../../library.bicep'

/* TYPES */

@description('A static IP configuration of the private endpoint.')
@export()
@sealed()
type IPConfiguration = {
	@description('The IP configuration name.')
	@minLength(1)
	name: string
	@description('The static IP configuration properties.')
	@sealed()
	properties: {
		@description('The target service group ID associated with the IP address.')
		@minLength(1)
		groupId: string
		@description('The target service member name associated with the IP address.')
		@minLength(1)
		memberName: string
		@description('The private IPv4 or IPv6 address within the subnet address range.')
		@minLength(1)
		privateIPAddress: string
	}
}

@description('A private DNS zone configuration in the private endpoint DNS zone group.')
@export()
@sealed()
type PrivateDnsZoneConfig = {
	@description('The private DNS zone configuration name.')
	@minLength(1)
	name: string
	@description('The private DNS zone configuration properties.')
	@sealed()
	properties: {
		@description('The ID of the Microsoft.Network/privateDnsZones resource.')
		privateDnsZoneId: string
	}
}

@description('A Microsoft.Network/privateEndpoints/privateDnsZoneGroups resource.')
@export()
@sealed()
type PrivateDnsZoneGroupResource = {
	@description('The private DNS zone group name.')
	@minLength(1)
	name: string
	@description('The private DNS zone group properties.')
	@sealed()
	properties: {
		@description('The configurations of existing private DNS zones linked to the private endpoint.')
		@minLength(1)
		@maxLength(5)
		@validate(
			value =>
				sys.length(value) < 2 || (Common.ContainsUniqueStrings(sys.map(
					value,
					item =>
						sys.toLower(item.name)
				)) && Common.ContainsUniqueStrings(sys.map(
					value,
					item =>
						sys.toLower(sys.last(sys.split(
							item.properties.privateDnsZoneId,
							'/'
						)))
				))),
			'Configuration names must be unique within privateDnsZoneConfigs, ignoring case.\r\nPrivate DNS zone names must be unique within privateDnsZoneConfigs, ignoring case.'
		)
		privateDnsZoneConfigs: PrivateDnsZoneConfig[]
	}
}
