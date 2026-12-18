List<Report> reportsToCheck=[SELECT Id,Name FROM Report WHERE FolderName='Lumina Reports'];
System.assertEquals(3,reportsToCheck.size());
for (Report report : reportsToCheck) {
    Reports.ReportResults data = Reports.ReportManager.runReport(report.Id,true);
    System.debug(report.Name+' groups: '+data.getGroupingsDown().getGroupings().size());
    System.assert(data.getGroupingsDown().getGroupings().size()>0);
}
Set<Id> demo = new Map<Id,Licensing_Request__c>([SELECT Id FROM Licensing_Request__c WHERE Request_Key__c LIKE 'LUM-DEMO-%']).keySet();
for (User u : [SELECT Id,Alias FROM User WHERE Username LIKE 'licensing.%@example.invalid']) {
    Integer readable=0;
    for(UserRecordAccess a : [SELECT RecordId,HasReadAccess FROM UserRecordAccess WHERE UserId=:u.Id AND RecordId IN :demo])
        if(a.HasReadAccess) readable++;
    System.debug(u.Alias+' visible requests: '+readable);
}
System.debug('Visible admin requests: '+LuminaDeskController.recent().size());
