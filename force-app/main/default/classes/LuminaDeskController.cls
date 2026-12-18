public with sharing class LuminaDeskController {
    @AuraEnabled(cacheable=true)
    public static List<Licensing_Request__c> recent() {
        List<Licensing_Request__c> requests = [SELECT Id, Name, Rights_Window__r.Media_Title__r.Name,
            Rights_Window__r.Channel__c, Rights_Window__r.Territory__c, Stage__c,
            Start_Date__c, End_Date__c, Proposed_Fee__c, List_Fee__c, Due_Date__c
            FROM Licensing_Request__c WITH USER_MODE ORDER BY LastModifiedDate DESC LIMIT 100];
        // Reviewers without Account access can still compare fees and terms.
        if (Schema.sObjectType.Licensing_Request__c.fields.Licensee__c.isAccessible() && Schema.sObjectType.Account.isAccessible()) {
            Map<Id,Licensing_Request__c> visible = new Map<Id,Licensing_Request__c>([
                SELECT Id, Licensee__r.Name FROM Licensing_Request__c WHERE Id IN :requests WITH USER_MODE
            ]);
            for (Licensing_Request__c r : requests) r.Licensee__r = visible.get(r.Id)?.Licensee__r;
        }
        return requests;
    }

    @AuraEnabled
    public static void advance(Id requestId, String action, String reference, Date signedOn) {
        Licensing_Request__c r = [SELECT Id, Stage__c FROM Licensing_Request__c
            WHERE Id = :requestId WITH USER_MODE FOR UPDATE];
        try {
            if (action == 'Submit' && r.Stage__c == 'Rights Cleared') {
                Approval.ProcessSubmitRequest submission = new Approval.ProcessSubmitRequest();
                submission.setObjectId(r.Id);
                submission.setProcessDefinitionNameOrId('Lumina_Price');
                Approval.process(submission);
                return;
            }
            if (action == 'Check rights' && r.Stage__c == 'Draft') {
                r.Stage__c = 'Rights Cleared';
            } else if (action == 'Sign' && r.Stage__c == 'Approved') {
                r.Stage__c = 'Signed';
                r.Signed_Reference__c = reference;
                r.Signed_On__c = signedOn;
            } else if (action == 'Revise' && r.Stage__c == 'Rejected') {
                r.Stage__c = 'Draft';
            } else {
                throw new AuraHandledException('Refresh and check the current stage.');
            }
            update as user r;
        } catch (DmlException ex) {
            throw new AuraHandledException(ex.getDmlMessage(0));
        }
    }
    @AuraEnabled(cacheable=true)
    public static Boolean isReviewer() {
        Id me = UserInfo.getUserId();
        return [SELECT COUNT() FROM GroupMember WHERE Group.DeveloperName='Lumina_Pricing'
                AND Group.Type='Queue' AND UserOrGroupId=:me] > 0;
    }

    @AuraEnabled
    public static void review(Id requestId, String decision, String comments) {
        if (!isReviewer() || (decision != 'Approve' && decision != 'Reject') || String.isBlank(comments))
            throw new AuraHandledException('A pricing reviewer must give a decision and a reason.');
        Licensing_Request__c request = [SELECT Id FROM Licensing_Request__c
            WHERE Id=:requestId AND Stage__c='Pending Approval' WITH USER_MODE];
        ProcessInstanceWorkitem item = [SELECT Id FROM ProcessInstanceWorkitem
            WHERE ProcessInstance.TargetObjectId=:request.Id AND ProcessInstance.ProcessDefinition.DeveloperName='Lumina_Price'
            LIMIT 1];
        Approval.ProcessWorkitemRequest answer = new Approval.ProcessWorkitemRequest();
        answer.setWorkitemId(item.Id);
        answer.setAction(decision);
        answer.setComments(comments);
        Approval.process(answer);
    }
}


