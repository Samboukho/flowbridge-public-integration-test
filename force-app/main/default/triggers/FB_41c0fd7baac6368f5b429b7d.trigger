trigger FB_41c0fd7baac6368f5b429b7d on Case (after insert) {
    FB_41c0fd7baac6368f5b429b7dService.notifyOwners(Trigger.new);
}
