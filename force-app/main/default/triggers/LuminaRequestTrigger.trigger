trigger LuminaRequestTrigger on Licensing_Request__c (before insert, before update, after update, before delete) {
    if (Trigger.isDelete) {
        for (Licensing_Request__c r : Trigger.old) {
            if (r.Stage__c != 'Draft') r.addError('Only drafts may be deleted.');
        }
    } else if (Trigger.isBefore) {
        LuminaRights.checkRequests(Trigger.new, Trigger.oldMap);
    } else {
        LuminaRights.createAgreements(Trigger.new, Trigger.oldMap);
    }
}
