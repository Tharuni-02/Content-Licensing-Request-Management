public without sharing class LuminaRenewal implements Queueable {
    public void execute(QueueableContext context) {
        Integer days = Lumina_Policy__mdt.getInstance('Default').Notice_Days__c.intValue();
        Date cutoff = Date.today().addDays(days);
        List<Task> tasks = new List<Task>();
        List<License_Agreement__c> due = [SELECT Id, Name, Licensing_Request__c,
            Licensing_Request__r.OwnerId, Effective_To__c FROM License_Agreement__c
            WHERE Renewal_Sent__c = false AND Effective_To__c >= TODAY AND Effective_To__c <= :cutoff
            AND Licensing_Request__r.Stage__c = 'Signed' LIMIT 200 FOR UPDATE];
        for (License_Agreement__c a : due) {
            tasks.add(new Task(Subject='Review renewal for ' + a.Name,
                WhatId=a.Licensing_Request__c, OwnerId=a.Licensing_Request__r.OwnerId,
                ActivityDate=Date.today(), Priority='High', Status='Not Started'));
            a.Renewal_Sent__c = true;
        }
        insert tasks;
        update due;
        if (due.size() == 200) System.enqueueJob(new LuminaRenewal());
    }
}
