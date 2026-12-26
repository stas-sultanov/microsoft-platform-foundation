metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = 'Provides typed configurations for Linux Microsoft.Compute/virtualMachines/extensions resources.'
metadata kind = 'Library'

/* TYPES */

@description('A Linux user or group with read access to the certificate private key.')
@sealed()
type CertificateAcl = {
	@description('The Linux group name.')
	@minLength(1)
	group: string?
	@description('The Linux user name.')
	@minLength(1)
	user: string?
}

@description('A Key Vault certificate monitored by the Linux extension.')
@sealed()
type ObservedCertificate = {
	@description('The additional Linux users and groups granted read access to the private key. Omit for no additional grants.')
	@validate(
		value =>
			sys.empty(sys.filter(
				value ?? [],
				acl =>
					acl.?user == null && acl.?group == null
			)),
		'At least one of user or group must be specified for each entry in acls.'
	)
	acls: CertificateAcl[]?
	@description('A user-assigned identity to use for this certificate instead of the extension identity.')
	@sealed()
	authenticationOverride: {
		@description('The client ID of the user-assigned identity.')
		@minLength(36)
		@maxLength(36)
		msiClientId: string
	}?
	@description('The directory where the certificate and private key are installed.')
	@minLength(1)
	certificateStoreLocation: string?
	@description('The versionless HTTPS secret URL of the certificate in Key Vault.')
	@minLength(1)
	url: string
}

/* TYPES - PROPERTIES */

@description('The properties of a Linux VM extension, selected by handler type.')
@discriminator('type')
@export()
type Properties =
	| PropertiesAADSSHLoginForLinux
	| PropertiesAzureMonitorLinuxAgent
	| PropertiesChangeTrackingLinux
	| PropertiesCustomScript
	| PropertiesGuestAttestation
	| PropertiesKeyVaultForLinux
	| PropertiesNetworkWatcherAgentLinux
	| PropertiesProxyAgentLinux

@description('Microsoft Entra SSH login for Linux.')
@export()
@sealed()
type PropertiesAADSSHLoginForLinux = {
	@description('Specifies whether Azure selects a newer minor version at deployment.')
	autoUpgradeMinorVersion: bool
	@description('The publisher.')
	publisher: 'Microsoft.Azure.ActiveDirectory'
	@description('Specifies whether Azure suppresses handler failures.')
	suppressFailures: bool
	@description('The handler type.')
	type: 'AADSSHLoginForLinux'
	@description('The handler version in major.minor format.')
	@minLength(3)
	typeHandlerVersion: string
}

@description('Azure Monitor Agent for Linux.')
@export()
@sealed()
type PropertiesAzureMonitorLinuxAgent = {
	@description('Specifies whether Azure selects a newer minor version at deployment.')
	autoUpgradeMinorVersion: bool
	@description('Specifies whether Azure automatically upgrades the installed handler when supported.')
	enableAutomaticUpgrade: bool
	@description('The publisher.')
	publisher: 'Microsoft.Azure.Monitor'
	@description('The agent identity configuration.')
	@sealed()
	settings: {
		@description('The user-assigned identity to use instead of the system-assigned identity.')
		@sealed()
		authentication: {
			@description('The managed identity selector.')
			@sealed()
			managedIdentity: {
				@description('The kind of managed identity identifier.')
				'identifier-name':
					| 'client_id'
					| 'mi_res_id'
					| 'object_id'
				@description('The client ID, resource ID, or object ID of the identity.')
				@minLength(1)
				'identifier-value': string
			}
		}?
	}?
	@description('Specifies whether Azure suppresses handler failures.')
	suppressFailures: bool
	@description('The handler type.')
	type: 'AzureMonitorLinuxAgent'
	@description('The handler version in major.minor format.')
	@minLength(3)
	typeHandlerVersion: string
}

@description('Change Tracking and Inventory for Linux with Azure Monitor Agent.')
@export()
@sealed()
type PropertiesChangeTrackingLinux = {
	@description('Specifies whether Azure selects a newer minor version at deployment.')
	autoUpgradeMinorVersion: bool
	@description('Specifies whether Azure automatically upgrades the installed handler when supported.')
	enableAutomaticUpgrade: bool
	@description('The publisher.')
	publisher: 'Microsoft.Azure.ChangeTrackingAndInventory'
	@description('Specifies whether Azure suppresses handler failures.')
	suppressFailures: bool
	@description('The handler type.')
	type: 'ChangeTracking-Linux'
	@description('The handler version in major.minor format.')
	@minLength(3)
	typeHandlerVersion: string
}

@description('Custom Script for Linux.')
@export()
@sealed()
type PropertiesCustomScript = {
	@description('Specifies whether Azure selects a newer minor version at deployment.')
	autoUpgradeMinorVersion: bool
	@description('The command or inline script and any files to download before execution.')
	@validate(
		value =>
			(value.?commandToExecute != null) != (value.?script != null),
		'Exactly one of commandToExecute or script must be specified.'
	)
	@sealed()
	protectedSettings: {
		@description('The command to execute instead of an inline script.')
		@minLength(1)
		commandToExecute: string?
		@description('The HTTPS files to download before execution.')
		@minLength(1)
		fileUris: string[]?
		@description('The identity for blob downloads. Use an empty object for the system-assigned identity.')
		@validate(
			value =>
				value.?clientId == null || value.?objectId == null,
			'managedIdentity must specify at most one of clientId or objectId.'
		)
		@sealed()
		managedIdentity: {
			@description('The client ID of a user-assigned identity.')
			@minLength(36)
			@maxLength(36)
			clientId: string?
			@description('The object ID of a user-assigned identity.')
			@minLength(36)
			@maxLength(36)
			objectId: string?
		}?
		@description('The Base64-encoded, optionally gzip-compressed shell script.')
		@minLength(1)
		@maxLength(262144)
		script: string?
	}
	@description('The publisher.')
	publisher: 'Microsoft.Azure.Extensions'
	@description('The public script execution options.')
	@sealed()
	settings: {
		@description('Specifies whether the handler skips converting DOS line endings to Unix line endings.')
		skipDos2Unix: bool
		@description('An integer to change to rerun the script.')
		@minValue(-2147483648)
		@maxValue(2147483647)
		timestamp: int
	}
	@description('Specifies whether Azure suppresses handler failures.')
	suppressFailures: bool
	@description('The handler type.')
	type: 'CustomScript'
	@description('The handler version in major.minor format.')
	@minLength(3)
	typeHandlerVersion: string
}

@description('Boot integrity monitoring with guest attestation for Linux.')
@export()
@sealed()
type PropertiesGuestAttestation = {
	@description('Specifies whether Azure selects a newer minor version at deployment.')
	autoUpgradeMinorVersion: bool
	@description('Specifies whether Azure automatically upgrades the installed handler when supported.')
	enableAutomaticUpgrade: bool
	@description('The publisher.')
	publisher: 'Microsoft.Azure.Security.LinuxAttestation'
	@description('Specifies whether Azure suppresses handler failures.')
	suppressFailures: bool
	@description('The handler type.')
	type: 'GuestAttestation'
	@description('The handler version in major.minor format.')
	@minLength(3)
	typeHandlerVersion: string
}

@description('Certificate synchronization from Azure Key Vault for Linux.')
@export()
@sealed()
type PropertiesKeyVaultForLinux = {
	@description('Specifies whether Azure selects a newer minor version at deployment.')
	autoUpgradeMinorVersion: bool
	@description('Specifies whether Azure automatically upgrades the installed handler when supported.')
	enableAutomaticUpgrade: bool
	@description('The publisher.')
	publisher: 'Microsoft.Azure.KeyVault'
	@description('The Key Vault authentication and certificate synchronization settings.')
	@sealed()
	settings: {
		@description('The identity used to read certificate secrets. Required for VMs with user-assigned identities.')
		@sealed()
		authenticationSettings: {
			@description('The client ID of the user-assigned identity.')
			@minLength(36)
			@maxLength(36)
			msiClientId: string
			@description('The Azure VM managed identity endpoint.')
			msiEndpoint: 'http://169.254.169.254/metadata/identity'
		}?
		@description('The certificate synchronization settings.')
		@sealed()
		secretsManagementSettings: {
			@description('The default directory for installed certificates and private keys.')
			@minLength(1)
			certificateStoreLocation: string
			@description('The certificates to install and monitor.')
			@minLength(1)
			observedCertificates: ObservedCertificate[]
			@description('The polling interval in seconds, from 300 to 3600.')
			@minLength(3)
			@maxLength(4)
			pollingIntervalInS: string
		}
	}
	@description('Specifies whether Azure suppresses handler failures.')
	suppressFailures: bool
	@description('The handler type.')
	type: 'KeyVaultForLinux'
	@description('The handler version in major.minor format.')
	@minLength(3)
	typeHandlerVersion: string
}

@description('Network Watcher Agent for Linux.')
@export()
@sealed()
type PropertiesNetworkWatcherAgentLinux = {
	@description('Specifies whether Azure selects a newer minor version at deployment.')
	autoUpgradeMinorVersion: bool
	@description('Specifies whether Azure automatically upgrades the installed handler when supported.')
	enableAutomaticUpgrade: bool
	@description('The publisher.')
	publisher: 'Microsoft.Azure.NetworkWatcher'
	@description('Specifies whether Azure suppresses handler failures.')
	suppressFailures: bool
	@description('The handler type.')
	type: 'NetworkWatcherAgentLinux'
	@description('The handler version in major.minor format.')
	@minLength(3)
	typeHandlerVersion: string
}

@description('Guest Proxy Agent for the Metadata Security Protocol on Linux.')
@export()
@sealed()
type PropertiesProxyAgentLinux = {
	@description('Specifies whether Azure selects a newer minor version at deployment.')
	autoUpgradeMinorVersion: bool
	@description('Specifies whether Azure automatically upgrades the installed handler when supported.')
	enableAutomaticUpgrade: bool
	@description('The publisher.')
	publisher: 'Microsoft.CPlat.ProxyAgent'
	@description('Specifies whether Azure suppresses handler failures.')
	suppressFailures: bool
	@description('The handler type.')
	type: 'ProxyAgentLinux'
	@description('The handler version in major.minor format.')
	@minLength(3)
	typeHandlerVersion: string
}

/* TYPES - RESOURCE */

@description('The configuration of a Microsoft.Compute/virtualMachines/extensions resource.')
@export()
@sealed()
type Resource = {
	@description('The name.')
	@minLength(1)
	name: string
	@description('The properties.')
	properties: Properties
}
