@IsTest
private class FB_ccccccccccccccccccccccccTest {
    @IsTest static void selectsPriorityAndDeduplicatesOwners() {
        Id owner = UserInfo.getUserId();
        Account account = new Account(Name = 'Case notice test', OwnerId = owner);
        insert account;
        Case matching = new Case(Priority = 'High', AccountId = account.Id);
        Case other = new Case(Priority = 'Low', OwnerId = owner);
        Case flowBridgeManaged = new Case(Priority = 'High', FlowBridge_Notification_Queue_Key__c = 'test-idempotency-key');
        System.assert(FB_ccccccccccccccccccccccccService.matchesPriority(matching));
        System.assertEquals(false, FB_ccccccccccccccccccccccccService.matchesPriority(other));
        System.assertEquals(false, FB_ccccccccccccccccccccccccService.matchesPriority(flowBridgeManaged), 'FlowBridge-created Cases are sent only through the persistent FlowBridge outbox.');
        List<Case> batch = new List<Case>();
        for (Integer i = 0; i < 199; i++) batch.add(matching);
        batch.add(other);
        System.assertEquals(new Set<String>{String.valueOf(owner)}, FB_ccccccccccccccccccccccccService.collectRecipients(batch));
        System.assertEquals(0, FB_ccccccccccccccccccccccccService.collectRecipients(new List<Case>{other}).size());
        FB_ccccccccccccccccccccccccService.observedRecipients = new Set<String>();
        matching.Subject = 'Case notice trigger test';
        matching.Status = 'New';
        matching.Origin = 'Phone';
        insert matching;
        
        System.assertEquals(new Set<String>{String.valueOf(owner)}, FB_ccccccccccccccccccccccccService.observedRecipients);
    }

    @IsTest static void skipsCasesWithoutEligibleOwners() {
        Case withoutAccount = new Case(Priority = 'High');
        List<Case> cases = new List<Case>{withoutAccount};
        System.assertEquals(0, FB_ccccccccccccccccccccccccService.collectRecipients(cases).size());
        Integer queriesBefore = Limits.getQueries();
        FB_ccccccccccccccccccccccccService.notifyOwners(cases);
        System.assertEquals(queriesBefore, Limits.getQueries());
    }
}
