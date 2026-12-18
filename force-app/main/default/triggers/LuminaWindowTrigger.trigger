trigger LuminaWindowTrigger on Rights_Window__c (before update, before delete) {
    Set<Id> used = new Set<Id>();
    for (AggregateResult result : [SELECT Rights_Window__c win, COUNT(Id) total
            FROM Licensing_Request__c WHERE Rights_Window__c IN :Trigger.oldMap.keySet()
            AND Stage__c NOT IN ('Draft','Cancelled','Rejected') GROUP BY Rights_Window__c])
        used.add((Id)result.get('win'));
    for (Rights_Window__c w : Trigger.isDelete ? Trigger.old : Trigger.new) {
        if (used.contains(w.Id)) w.addError('This window is in use. Add a new window for revised terms.');
    }
}
