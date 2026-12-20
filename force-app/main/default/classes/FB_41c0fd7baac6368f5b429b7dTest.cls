@IsTest
private class FB_41c0fd7baac6368f5b429b7dTest {
    @IsTest static void selectsPriorityAndDeduplicatesOwners() {
        Id owner = UserInfo.getUserId();
        Account account = new Account(Name = 'Case notice test', OwnerId = owner);
        insert account;
        Case matching = new Case(Priority = 'High', AccountId = account.Id);
        Case other = new Case(Priority = 'Low', OwnerId = owner);
        Case flowBridgeManaged = new Case(Priority = 'High', FlowBridge_Notification_Queue_Key__c = 'test-idempotency-key');
        System.assert(FB_41c0fd7baac6368f5b429b7dService.matchesPriority(matching));
        System.assertEquals(false, FB_41c0fd7baac6368f5b429b7dService.matchesPriority(other));
        System.assertEquals(false, FB_41c0fd7baac6368f5b429b7dService.matchesPriority(flowBridgeManaged), 'FlowBridge-created Cases are sent only through the persistent FlowBridge outbox.');
        List<Case> batch = new List<Case>();
        for (Integer i = 0; i < 199; i++) batch.add(matching);
        batch.add(other);
        System.assertEquals(new Set<String>{String.valueOf(owner)}, FB_41c0fd7baac6368f5b429b7dService.collectRecipients(batch));
        System.assertEquals(0, FB_41c0fd7baac6368f5b429b7dService.collectRecipients(new List<Case>{other}).size());
        FB_41c0fd7baac6368f5b429b7dService.observedRecipients = new Set<String>();
        matching.Subject = 'Case notice trigger test';
        matching.Status = 'New';
        matching.Origin = 'Phone';
        insert matching;
        
        System.assertEquals(new Set<String>{String.valueOf(owner)}, FB_41c0fd7baac6368f5b429b7dService.observedRecipients,
            'The exact packaged notification type and envelope must be ready before marking recipients prepared.');
    }

    @IsTest static void refusesUnreadableOrMissingNotificationType() {
        try {
            FB_41c0fd7baac6368f5b429b7dService.requireNotificationType(false, new List<CustomNotificationType>());
            System.assert(false, 'An unreadable notification type must be refused.');
        } catch (Exception error) {
            System.assert(error.getTypeName().endsWith('NotificationTypeAccessException'), error.getTypeName());
        }
        try {
            FB_41c0fd7baac6368f5b429b7dService.requireNotificationType(true, new List<CustomNotificationType>());
            System.assert(false, 'A missing notification type must be refused.');
        } catch (Exception error) {
            System.assert(error.getTypeName().endsWith('MissingNotificationTypeException'), error.getTypeName());
        }
    }

    @IsTest static void skipsCasesWithoutEligibleOwners() {
        Case withoutAccount = new Case(Priority = 'High');
        List<Case> cases = new List<Case>{withoutAccount};
        System.assertEquals(0, FB_41c0fd7baac6368f5b429b7dService.collectRecipients(cases).size());
        Integer queriesBefore = Limits.getQueries();
        FB_41c0fd7baac6368f5b429b7dService.notifyOwners(cases);
        System.assertEquals(queriesBefore, Limits.getQueries());
    }
}
