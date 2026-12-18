List<Account> clients = [SELECT Id FROM Account WHERE Name LIKE 'Lumina Demo - %' ORDER BY Name LIMIT 3];
List<Rights_Window__c> windows = [SELECT Id, Territory__c, Media_Title__r.Monthly_Rate__c FROM Rights_Window__c
    WHERE Source_Contract__c LIKE 'LM-%' ORDER BY Source_Contract__c LIMIT 6];
Set<String> keys = new Set<String>();
for(Licensing_Request__c r : [SELECT Request_Key__c FROM Licensing_Request__c WHERE Request_Key__c LIKE 'LUM-DEMO-%']) keys.add(r.Request_Key__c);
List<Licensing_Request__c> drafts = new List<Licensing_Request__c>();
for(Integer i=0; i<9; i++) {
    String key='LUM-DEMO-'+i;
    if(keys.contains(key)) continue;
    Rights_Window__c w=windows[Math.mod(i,6)];
    Date start=Date.today().addDays(i*4);
    Integer periods=i==0?1:2;
    drafts.add(new Licensing_Request__c(Request_Key__c=key, Licensee__c=clients[Math.mod(i,3)].Id,
        Rights_Window__c=w.Id, Start_Date__c=start, End_Date__c=start.addDays(periods*30-1),
        Proposed_Fee__c=w.Media_Title__r.Monthly_Rate__c*periods*(i==4?0.45:0.95),
        Exclusive__c=false,Stage__c='Draft',Review_Notes__c=i==4?'Client requests a 55% launch discount':'Regional release campaign'));
}
insert drafts;
for(Licensing_Request__c r : drafts) {
    Integer i=Integer.valueOf(r.Request_Key__c.substringAfterLast('-'));
    if(i>=6) continue;
    LuminaDeskController.advance(r.Id,'Check rights',null,null);
    if(i==5) continue;
    LuminaDeskController.advance(r.Id,'Submit',null,null);
    if(i==3) continue;
    Approval.ProcessWorkitemRequest decision = new Approval.ProcessWorkitemRequest();
    decision.setWorkitemId([SELECT Id FROM ProcessInstanceWorkitem WHERE ProcessInstance.TargetObjectId=:r.Id LIMIT 1].Id);
    decision.setAction(i==4?'Reject':'Approve');
    decision.setComments(i==4?'Discount too high. Please renegotiate.':'Demo terms within pricing policy.');
    Approval.process(decision);
    if(i<2) LuminaDeskController.advance(r.Id,'Sign','LUM-CONTRACT-'+i,Date.today());
}
System.debug('Added requests: '+drafts.size());
