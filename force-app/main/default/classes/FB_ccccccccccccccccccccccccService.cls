public with sharing class FB_ccccccccccccccccccccccccService {
    @TestVisible private static Set<String> observedRecipients;

    @TestVisible private static Boolean isFlowBridgeManaged(Case item) {
        return !String.isBlank(item.FlowBridge_Notification_Queue_Key__c);
    }

    @TestVisible private static Boolean matchesPriority(Case item) {
        return !isFlowBridgeManaged(item) && 'High' == item.Priority;
    }

    private static void addUser(Set<String> recipients, Id owner) {
        if (owner != null && owner.getSObjectType() == User.SObjectType) {
            recipients.add(String.valueOf(owner));
        }
    }

    @TestVisible private static Set<String> collectRecipients(List<Case> cases) {
        Set<String> recipients = new Set<String>();
        Set<Id> accountIds = new Set<Id>();
        for (Case item : cases) {
            if (matchesPriority(item) && item.AccountId != null) accountIds.add(item.AccountId);
        }
        if (accountIds.isEmpty()) return recipients;
        for (Account account : [SELECT OwnerId FROM Account WHERE Id IN :accountIds WITH USER_MODE]) {
            addUser(recipients, account.OwnerId);
        }
        return recipients;
    }

    public static void notifyOwners(List<Case> cases) {
        try {
        Set<String> recipients = collectRecipients(cases);
        if (recipients.isEmpty()) return;
        Messaging.CustomNotification notice = new Messaging.CustomNotification();
        notice.setTitle('Case activity');
        notice.setBody('Review your work in Salesforce.');
        notice.setTargetPageRef('{"type":"standard__objectPage","attributes":{"objectApiName":"Case","actionName":"list"}}');
        if (Test.isRunningTest() && observedRecipients != null) {
            observedRecipients.addAll(recipients);
            return;
        }
            if (!Schema.sObjectType.CustomNotificationType.isAccessible()) {
                throw new NotificationTypeAccessException('The current user cannot read FlowBridge_Case_Notice.');
            }
            List<CustomNotificationType> types = [SELECT Id FROM CustomNotificationType
                WHERE DeveloperName = 'FlowBridge_Case_Notice' AND NamespacePrefix = null LIMIT 1];
            if (types.isEmpty()) throw new MissingNotificationTypeException('Configure FlowBridge_Case_Notice before enabling this automation.');
            notice.setNotificationTypeId(types[0].Id);
            notice.send(recipients);
        } catch (Exception notificationError) {
            System.debug(LoggingLevel.ERROR, 'FlowBridge operation=notifyOwners failed; cause='
                + notificationError.getTypeName());
        }
    }

    private class MissingNotificationTypeException extends Exception {}
    private class NotificationTypeAccessException extends Exception {}
}
