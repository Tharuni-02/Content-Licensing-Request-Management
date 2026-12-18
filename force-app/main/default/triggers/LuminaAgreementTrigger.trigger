trigger LuminaAgreementTrigger on License_Agreement__c (before insert, before update, before delete) {
    if (Trigger.isInsert && !LuminaRights.issuing()) {
        for (License_Agreement__c a : Trigger.new) a.addError('Sign an approved request to issue a contract.');
    }
    if (Trigger.isDelete) {
        for (License_Agreement__c a : Trigger.old) a.addError('Retain the agreement for audit.');
    }
    if (Trigger.isUpdate) {
        for (License_Agreement__c a : Trigger.new) {
            License_Agreement__c old = Trigger.oldMap.get(a.Id);
            if (a.Fee__c != old.Fee__c || a.Contract_Number__c != old.Contract_Number__c ||
                a.Effective_From__c != old.Effective_From__c || a.Effective_To__c != old.Effective_To__c)
                a.addError('Signed agreement terms are permanent.');
        }
    }
}
