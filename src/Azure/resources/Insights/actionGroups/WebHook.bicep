metadata author = {
	fullName: 'Stas Sultanov'
	profiles: {
		gitHub: 'https://github.com/stas-sultanov'
		linkedIn: 'https://www.linkedin.com/in/stas-sultanov'
	}
}
metadata description = '''
Provisions a Microsoft.Insights/actionGroups resource for webhook notifications.

Decisions:
- Supports only webhook receivers.
'''
metadata kind = 'ResourceSpec'

/* SCOPE */

targetScope = 'resourceGroup'

/* IMPORTS */

import * as AuthorizationRoleAssignments from '../../Authorization/roleAssignments/library.bicep'

import * as Common from '../../library.bicep'

import * as InsightsActionGroups from 'library.bicep'

/* FUNCTIONS */

@description('Creates a webhook receiver authenticated with Microsoft Entra ID.')
func CreateWebhookReceiverAuthEntra(
	item InsightsActionGroups.WebhookReceiverAuthEntra
) resourceInput<'Microsoft.Insights/actionGroups@2024-10-01-preview'>.properties.webhookReceivers[*] => {
	identifierUri: item.identifierUri
	name: item.name
	objectId: item.objectId
	serviceUri: item.serviceUri
	tenantId: item.tenantId
	useAadAuth: true
	useCommonAlertSchema: item.?useCommonAlertSchema
}

@description('Creates a webhook receiver authenticated with credentials in its URI.')
func CreateWebhookReceiverAuthKey(
	item InsightsActionGroups.WebhookReceiverAuthKey
) resourceInput<'Microsoft.Insights/actionGroups@2024-10-01-preview'>.properties.webhookReceivers[*] => {
	name: item.name
	serviceUri: item.serviceUri
	useAadAuth: false
	useCommonAlertSchema: item.?useCommonAlertSchema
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
@secure()
@sealed()
param settings {
	@description('The identity.')
	identity: Common.Identity
	@description('The geo-location.')
	location: string
	@description('The name.')
	@minLength(1)
	@maxLength(260)
	name: string
	@description('The configurable properties.')
	@sealed()
	properties: {
		@description('Specifies whether this action group is enabled.')
		enabled: bool
		@description('The short name of the action group.')
		groupShortName: resourceInput<'Microsoft.Insights/actionGroups@2024-10-01-preview'>.properties.groupShortName
		@description('The webhook receivers.')
		@minLength(1)
		@maxLength(10)
		@validate(
			value =>
				Common.ContainsUniqueStrings(sys.map(
					value,
					item =>
						item.name
				)),
			'Webhook receiver names must be unique within webhookReceivers.'
		)
		webhookReceivers: InsightsActionGroups.WebhookReceiver[]
	}
	@description('The tags.')
	tags: Common.Tags
}

/* RESOURCES */

#disable-next-line use-recent-api-versions // The preview version is required for the action group managed identity used by Foundation for Network Security Perimeter (NSP) integration.
resource Insights_actionGroups_ 'Microsoft.Insights/actionGroups@2024-10-01-preview' = {
	identity: settings.identity
	location: settings.location
	name: settings.name
	properties: {
		enabled: settings.properties.enabled
		groupShortName: settings.properties.groupShortName
		webhookReceivers: sys.map(
			settings.properties.webhookReceivers,
			item =>
				item.type == 'AuthEntra'
					? CreateWebhookReceiverAuthEntra(item)
					: CreateWebhookReceiverAuthKey(item)
		)
	}
	tags: settings.tags
}

/* EXTENSIONS */

resource Authorization_roleAssignments_ 'Microsoft.Authorization/roleAssignments@2022-04-01' = [
	for item in AuthorizationRoleAssignments.CreateArray(
		Insights_actionGroups_.id,
		extensions.?Authorization.roleAssignments ?? []
	): {
		name: item.name
		properties: item.properties
		scope: Insights_actionGroups_
	}
]
