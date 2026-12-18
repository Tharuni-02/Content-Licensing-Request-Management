User coordinator = [SELECT Id FROM User WHERE Alias='licCoor' AND Username LIKE 'licensing.coordinator.%@example.invalid' LIMIT 1];
List<Licensing_Request__c> drafts = [SELECT Id, OwnerId FROM Licensing_Request__c
    WHERE Request_Key__c IN ('LUM-DEMO-6','LUM-DEMO-7') AND Stage__c='Draft' AND OwnerId != :coordinator.Id];
for(Licensing_Request__c r : drafts) r.OwnerId = coordinator.Id;
update drafts;
List<Task> tasks = [SELECT Id,WhatId FROM Task WHERE Subject='Check source rights and pricing'
    AND IsClosed=false AND WhatId IN (SELECT Id FROM Licensing_Request__c WHERE Request_Key__c LIKE 'LUM-DEMO-%')];
Map<Id,Licensing_Request__c> requests = new Map<Id,Licensing_Request__c>([SELECT Id,Stage__c,OwnerId FROM Licensing_Request__c WHERE Request_Key__c LIKE 'LUM-DEMO-%']);
for(Task t : tasks) {
    Licensing_Request__c r=requests.get(t.WhatId);
    if(r.Stage__c!='Draft') t.Status='Completed';
    else t.OwnerId=r.OwnerId;
}
update tasks;
Id reviewers=[SELECT Id FROM Group WHERE DeveloperName='Lumina_Reviewers' AND Type='Regular'].Id;
List<Licensing_Request__Share> shares=new List<Licensing_Request__Share>();
for(Licensing_Request__c r : requests.values()) {
    if(r.Stage__c=='Pending Approval' && [SELECT COUNT() FROM Licensing_Request__Share WHERE UserOrGroupId=:reviewers AND ParentId=:r.Id]==0)
        shares.add(new Licensing_Request__Share(ParentId=r.Id,UserOrGroupId=reviewers,AccessLevel='Read',RowCause=Schema.Licensing_Request__Share.RowCause.Manual));
}
insert shares;
