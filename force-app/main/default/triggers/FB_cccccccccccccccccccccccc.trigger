trigger FB_cccccccccccccccccccccccc on Case (after insert) {
    FB_ccccccccccccccccccccccccService.notifyOwners(Trigger.new);
}
