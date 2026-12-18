for(AggregateResult row : [SELECT Stage__c, COUNT(Id) qty, SUM(Proposed_Fee__c) value FROM Licensing_Request__c WHERE Request_Key__c LIKE 'LUM-DEMO-%' GROUP BY Stage__c]) System.debug(row);
System.debug([SELECT Name,Renewal_Sent__c,Fee__c FROM License_Agreement__c WHERE Contract_Number__c LIKE 'LUM-CONTRACT-%']);
System.debug([SELECT State, NextFireTime FROM CronTrigger WHERE CronJobDetail.Name='Lumina nightly expiry']);
System.debug([SELECT Id,Title FROM Dashboard WHERE Title='Lumina licensing overview']);
System.debug([SELECT Id,Name FROM Report WHERE FolderName='Lumina Reports']);
System.debug([SELECT Status,NumberOfErrors FROM AsyncApexJob WHERE ApexClass.Name IN ('LuminaExpiry','LuminaRenewal') ORDER BY CreatedDate DESC LIMIT 5]);
System.debug([SELECT COUNT() FROM Task WHERE Subject LIKE 'Review renewal for LA-%']);
System.debug('Desk rows '+LuminaDeskController.recent().size());
