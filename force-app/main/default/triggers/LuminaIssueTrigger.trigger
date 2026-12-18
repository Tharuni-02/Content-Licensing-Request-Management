// Only send an identifier. A delivery system must check current rights before release.
trigger LuminaIssueTrigger on License_Agreement__c (after insert) {
    List<Lumina_Issued__e> notices = new List<Lumina_Issued__e>();
    for (License_Agreement__c a : Trigger.new) {
        notices.add(new Lumina_Issued__e(Agreement_Id__c = a.Id));
    }
    List<Database.SaveResult> results = EventBus.publish(notices);
    for (Integer i=0; i<results.size(); i++) {
        if (!results[i].isSuccess()) Trigger.new[i].addError('Unable to queue the delivery notice.');
    }
}
