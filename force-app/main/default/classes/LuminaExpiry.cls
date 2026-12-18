public without sharing class LuminaExpiry implements Database.Batchable<SObject>, Schedulable {
    public void execute(SchedulableContext context) {
        Database.executeBatch(new LuminaExpiry(), 200);
    }
    public Database.QueryLocator start(Database.BatchableContext context) {
        return Database.getQueryLocator([SELECT Id FROM Licensing_Request__c
            WHERE Stage__c = 'Signed' AND End_Date__c < TODAY]);
    }
    public void execute(Database.BatchableContext context, List<Licensing_Request__c> rows) {
        for (Licensing_Request__c r : rows) r.Stage__c = 'Expired';
        update rows;
    }
    public void finish(Database.BatchableContext context) {
        if (!Lumina_Settings__c.getOrgDefaults().Pause_Reminders__c)
            System.enqueueJob(new LuminaRenewal());
    }
}
