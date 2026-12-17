metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.Compute/virtualMachines resource for a security-hardened standalone Linux virtual machine with an existing managed OS disk, Entra SSH access, Azure Monitor Agent, and optional extensions.

Decisions:
- Uses regular priority without an availability set or virtual machine scale set.
- Attaches existing disks and network interfaces, detaching them when the VM is deleted. The first network interface is primary.
- The consumer verifies that the OS disk has Linux, the Azure VM agent, disabled password authentication, and compatibility with Trusted Launch and the VM size.
- Configures patching without provisioning a local account or SSH key.
- Enforces the Metadata Security Protocol (MSP) for IMDS and WireServer. MSP is incompatible with Azure Backup and ephemeral OS disks.
- The consumer verifies MSP support for the Linux distribution, architecture, and region and registers Microsoft.Compute/ProxyAgentPreview on the subscription.
- Uses customer-scheduled InGuestPatch maintenance and reboots only when required.
- Installs Entra SSH, Azure Monitor Agent, and Guest Attestation; additional extensions run sequentially afterward.
- Guest Attestation requires outbound access to Azure Attestation.
- Azure Monitor Agent data collection requires a data collection rule.
- The consumer must use no caching for data disks larger than 4095 GiB.
- The consumer must keep secrets out of extension names and public settings.
'''
metadata kind = 'ResourceSpec'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../Authorization/roleAssignments/library.bicep'

import * as Common from '../../library.bicep'

import * as InsightsDataCollectionRuleAssociations from '../../Insights/dataCollectionRuleAssociations/library.bicep'

import * as MaintenanceConfigurationAssignments from '../../Maintenance/configurationAssignments/library.bicep'

/* TYPES */

@description('An existing managed data disk to attach to the virtual machine and retain when the virtual machine is deleted.')
@sealed()
type DataDisk = {
	@description('The disk caching mode.')
	caching: resourceInput<'Microsoft.Compute/virtualMachines@2026-04-01'>.properties.storageProfile.dataDisks[*].caching
	@description('The logical unit number. It must be unique within the virtual machine.')
	@minValue(0)
	@maxValue(63)
	lun: int
	@description('The managed data disk to attach.')
	managedDisk: Common.ReferenceById
}

@description('An additional Linux VM extension.')
@sealed()
type ExtensionResourceInput = {
	@description('The extension name. It must equal the extension type and be unique among all extensions; the Entra login, Azure Monitor Agent, and Guest Attestation names are reserved.')
	@minLength(1)
	@maxLength(64)
	name: string
	@description('The configurable extension properties. Failure suppression and custom dependency graphs are not exposed.')
	@sealed()
	properties: {
		@description('Specifies whether a newer minor handler version is selected during deployment. Defaults to true.')
		autoUpgradeMinorVersion: bool?
		@description('Specifies whether the platform automatically upgrades the extension when supported by its handler. Defaults to true.')
		enableAutomaticUpgrade: bool?
		@description('A value changed by the consumer to force the extension handler to run again.')
		forceUpdateTag: string?
		@description('The protected, handler-specific configuration. The resources parameter is secure.')
		protectedSettings: resourceInput<'Microsoft.Compute/virtualMachines/extensions@2026-04-01'>.properties.protectedSettings?
		@description('The extension publisher.')
		@minLength(1)
		publisher: string
		@description('The public, handler-specific configuration. Secrets must be supplied through protectedSettings.')
		settings: resourceInput<'Microsoft.Compute/virtualMachines/extensions@2026-04-01'>.properties.settings?
		@description('The extension handler type.')
		@minLength(1)
		type: string
		@description('The Major.Minor extension handler version. Use the latest available version.')
		@minLength(1)
		typeHandlerVersion: string
	}
}

@description('An existing bootable managed Linux OS disk with the Azure VM agent, created separately from an image. The VM deployment does not provision a local user or SSH key.')
@sealed()
type OsDisk = {
	@description('The disk caching mode.')
	caching: resourceInput<'Microsoft.Compute/virtualMachines@2026-04-01'>.properties.storageProfile.osDisk.caching
	@description('The managed OS disk to attach.')
	managedDisk: Common.ReferenceById
}

/* PARAMETERS */

@description('VM-scoped Azure resources. Requires a customer-scheduled InGuestPatch maintenance assignment.')
@sealed()
param extensions {
	@sealed()
	Authorization: {
		roleAssignments: AuthorizationRoleAssignments.ResourceInput[]
	}?
	@sealed()
	Insights: {
		dataCollectionRuleAssociations: InsightsDataCollectionRuleAssociations.Resource[]
	}?
	@description('The required customer-scheduled guest patch configuration.')
	@sealed()
	Maintenance: {
		@description('At least one scheduled InGuestPatch assignment.')
		@minLength(1)
		@validate(
			value =>
				sys.length(sys.filter(
					value,
					item =>
						sys.empty(item.properties.?maintenanceConfigurationId)
				)) == 0,
			'Each assignment must reference a maintenance configuration.'
		)
		configurationAssignments: MaintenanceConfigurationAssignments.Resource[]
	}
}

@description('The child resources.')
@secure()
@sealed()
param resources {
	@description('The additional VM extensions. Entra login, Azure Monitor Agent, and Guest Attestation are installed internally and must not be supplied. Additional extensions deploy sequentially in array order.')
	@validate(
		value =>
			Common.ContainsUniqueStrings(sys.map(
				value,
				item =>
					sys.toLower(item.name)
			)) && sys.empty(sys.filter(
				value,
				item =>
					sys.toLower(item.name) != sys.toLower(item.properties.type)
			)) && sys.empty(sys.filter(
				value,
				item =>
					sys.contains(
						[
							'aadsshloginforlinux'
							'guestattestation'
							'azuremonitorlinuxagent'
						],
						sys.toLower(item.name)
					) || sys.contains(
						[
							'aadsshloginforlinux'
							'guestattestation'
							'azuremonitorlinuxagent'
						],
						sys.toLower(item.properties.type)
					)
			)),
		'''
extensions.name values must be unique, ignoring case.
extensions.name must equal extensions.properties.type, ignoring case.
extensions.name and extensions.properties.type must not be "AADSSHLoginForLinux", "AzureMonitorLinuxAgent", or "GuestAttestation", ignoring case.
'''
	)
	extensions: ExtensionResourceInput[]
}

@description('The resource settings.')
@sealed()
param settings {
	@description('The identity.')
	@discriminator('type')
	identity:
		| Common.IdentitySystemAndUserAssigned
		| Common.IdentitySystemAssigned
	@description('The geo-location.')
	location: string
	@description('The name.')
	@minLength(1)
	@maxLength(64)
	name: string
	@description('The configurable properties.')
	@sealed()
	properties: {
		@description('The native VM application profile for Azure Compute Gallery applications.')
		applicationProfile: resourceInput<'Microsoft.Compute/virtualMachines@2026-04-01'>.properties.applicationProfile?
		@description('The existing capacity reservation group.')
		@sealed()
		capacityReservation: {
			@description('The reference to the Microsoft.Compute/capacityReservationGroups resource.')
			capacityReservationGroup: Common.ReferenceById
		}?
		@description('The hardware settings.')
		@sealed()
		hardwareProfile: {
			@description('The virtual machine size.')
			vmSize: resourceInput<'Microsoft.Compute/virtualMachines@2026-04-01'>.properties.hardwareProfile.vmSize
		}
		@description('The network profile.')
		@sealed()
		networkProfile: {
			@description('One or more existing NICs, retained when the VM is deleted. The first NIC is primary; network configuration is owned by the consumer.')
			@minLength(1)
			networkInterfaces: Common.ReferenceById[]
		}
		@description('The existing Linux OS disk and any existing managed data disks to attach.')
		@sealed()
		storageProfile: {
			@description('The existing managed data disks to attach. Logical unit numbers must be unique.')
			@maxLength(64)
			@validate(
				value =>
					sys.length(sys.union(
						sys.map(
							value ?? [],
							item =>
								item.lun
						),
						[]
					)) == sys.length(value ?? []),
				'Data disk logical unit numbers must be unique.'
			)
			dataDisks: DataDisk[]?
			@description('The existing bootable managed Linux OS disk with the Azure VM agent.')
			osDisk: OsDisk
		}
	}
	@description('The tags.')
	tags: Common.Tags
	@description('The availability zone of a zonal virtual machine, or null for a regional virtual machine. A zonal virtual machine requires disks in the same zone or zone-redundant disks; a regional virtual machine requires regional or zone-redundant disks.')
	zones:
		| [
			'1'
		]
		| [
			'2'
		]
		| [
			'3'
		]
		| null
}

/* VARIABLES */

/* RESOURCES */

resource Compute_virtualMachines_ 'Microsoft.Compute/virtualMachines@2026-04-01' = {
	identity: settings.identity
	location: settings.location
	name: settings.name
	properties: {
		applicationProfile: settings.properties.?applicationProfile
		capacityReservation: settings.properties.?capacityReservation
		diagnosticsProfile: {
			bootDiagnostics: {
				enabled: true
			}
		}
		hardwareProfile: settings.properties.hardwareProfile
		networkProfile: {
			networkInterfaces: [
				for (item, index) in settings.properties.networkProfile.networkInterfaces: {
					id: settings.properties.networkProfile.networkInterfaces[index].id
					properties: {
						deleteOption: 'Detach'
						primary: index == 0
					}
				}
			]
		}
		osProfile: {
			linuxConfiguration: {
				patchSettings: {
					assessmentMode: 'AutomaticByPlatform'
					automaticByPlatformSettings: {
						bypassPlatformSafetyChecksOnUserSchedule: true
						rebootSetting: 'IfRequired'
					}
					patchMode: 'AutomaticByPlatform'
				}
			}
		}
		priority: 'Regular'
		securityProfile: {
			proxyAgentSettings: {
				addProxyAgentExtension: true
				enabled: true
				imds: {
					mode: 'Enforce'
				}
				wireServer: {
					mode: 'Enforce'
				}
			}
			securityType: 'TrustedLaunch'
			uefiSettings: {
				secureBootEnabled: true
				vTpmEnabled: true
			}
		}
		storageProfile: {
			dataDisks: [
				for item in settings.properties.storageProfile.?dataDisks ?? []: {
					caching: item.caching
					createOption: 'Attach'
					deleteOption: 'Detach'
					lun: item.lun
					managedDisk: item.managedDisk
				}
			]
			osDisk: {
				caching: settings.properties.storageProfile.osDisk.caching
				createOption: 'Attach'
				deleteOption: 'Detach'
				managedDisk: settings.properties.storageProfile.osDisk.managedDisk
				osType: 'Linux'
			}
		}
	}
	tags: settings.tags
	zones: settings.?zones
}

@batchSize(1)
resource Compute_virtualMachines_extensions_ 'Microsoft.Compute/virtualMachines/extensions@2026-04-01' = [
	for item in resources.extensions: {
		location: settings.location
		name: item.name
		parent: Compute_virtualMachines_
		properties: {
			autoUpgradeMinorVersion: item.properties.?autoUpgradeMinorVersion ?? true
			enableAutomaticUpgrade: item.properties.?enableAutomaticUpgrade ?? true
			forceUpdateTag: item.properties.?forceUpdateTag
			protectedSettings: item.properties.?protectedSettings
			publisher: item.properties.publisher
			settings: item.properties.?settings
			suppressFailures: false
			type: item.properties.type
			typeHandlerVersion: item.properties.typeHandlerVersion
		}
		tags: settings.tags
		dependsOn: [
			Compute_virtualMachines_extensions__EntraLogin
			Compute_virtualMachines_extensions__GuestAttestation
			Compute_virtualMachines_extensions__MonitorAgent
		]
	}
]

resource Compute_virtualMachines_extensions__EntraLogin 'Microsoft.Compute/virtualMachines/extensions@2026-04-01' = {
	location: settings.location
	name: 'AADSSHLoginForLinux'
	parent: Compute_virtualMachines_
	properties: {
		autoUpgradeMinorVersion: true
		publisher: 'Microsoft.Azure.ActiveDirectory'
		suppressFailures: false
		type: 'AADSSHLoginForLinux'
		typeHandlerVersion: '1.0'
	}
	tags: settings.tags
}

resource Compute_virtualMachines_extensions__GuestAttestation 'Microsoft.Compute/virtualMachines/extensions@2026-04-01' = {
	location: settings.location
	name: 'GuestAttestation'
	parent: Compute_virtualMachines_
	properties: {
		autoUpgradeMinorVersion: true
		enableAutomaticUpgrade: true
		publisher: 'Microsoft.Azure.Security.LinuxAttestation'
		settings: {
			AttestationConfig: {
				AscSettings: {
					ascReportingEndpoint: ''
					ascReportingFrequency: ''
				}
				MaaSettings: {
					maaEndpoint: ''
					maaTenantName: 'GuestAttestation'
				}
				disableAlerts: 'false'
				useCustomToken: 'false'
			}
		}
		suppressFailures: false
		type: 'GuestAttestation'
		typeHandlerVersion: '1.0'
	}
	tags: settings.tags
}

resource Compute_virtualMachines_extensions__MonitorAgent 'Microsoft.Compute/virtualMachines/extensions@2026-04-01' = {
	location: settings.location
	name: 'AzureMonitorLinuxAgent'
	parent: Compute_virtualMachines_
	properties: {
		autoUpgradeMinorVersion: true
		enableAutomaticUpgrade: true
		publisher: 'Microsoft.Azure.Monitor'
		suppressFailures: false
		type: 'AzureMonitorLinuxAgent'
		typeHandlerVersion: '1.45'
	}
	tags: settings.tags
}

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		Compute_virtualMachines_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: Compute_virtualMachines_
	}
]

resource Insights_dataCollectionRuleAssociations_ 'Microsoft.Insights/dataCollectionRuleAssociations@2024-03-11' = [
	for item in extensions.?Insights.dataCollectionRuleAssociations ?? []: {
		name: item.name
		properties: item.properties
		scope: Compute_virtualMachines_
	}
]

resource Maintenance_configurationAssignments_ 'Microsoft.Maintenance/configurationAssignments@2023-04-01' = [
	for item in extensions.?Maintenance.configurationAssignments ?? []: {
		location: settings.location
		name: item.name
		properties: item.properties
		scope: Compute_virtualMachines_
	}
]
