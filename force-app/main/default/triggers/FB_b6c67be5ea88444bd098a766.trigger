trigger FB_b6c67be5ea88444bd098a766 on Case (after insert) {
    FB_b6c67be5ea88444bd098a766Service.notifyOwners(Trigger.new);
}
