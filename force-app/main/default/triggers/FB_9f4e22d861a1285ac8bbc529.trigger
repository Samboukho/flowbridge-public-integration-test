trigger FB_9f4e22d861a1285ac8bbc529 on Case (after insert) {
    FB_9f4e22d861a1285ac8bbc529Service.notifyOwners(Trigger.new);
}
