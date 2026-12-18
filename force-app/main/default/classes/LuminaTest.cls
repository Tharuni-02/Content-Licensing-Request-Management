@IsTest
private class LuminaTest {
    @IsTest static void signedDeal() {
        Licensing_Request__c r = LuminaTestData.draft();
        insert r;
        Licensing_Request__c rival = r.clone();
        insert rival;
        LuminaTestData.decide(r.Id,'Approve');
        LuminaTestData.decide(rival.Id,'Approve');
        LuminaDeskController.advance(r.Id,'Sign','A-101',Date.today());
        License_Agreement__c a = [SELECT Fee__c,Contract_Number__c FROM License_Agreement__c LIMIT 1];
        System.assertEquals(1800,a.Fee__c);
        System.assertEquals('A-101',a.Contract_Number__c);
        System.assertEquals(1,[SELECT Agreement_Count__c FROM Licensing_Request__c WHERE Id=:r.Id].Agreement_Count__c);
        System.assertEquals(2000,LuminaDeskController.recent()[0].List_Fee__c);
        try {
            LuminaDeskController.advance(rival.Id,'Sign','A-102',Date.today());
            System.assert(false,'Conflicting signature should fail');
        } catch (AuraHandledException expected) { System.assertEquals(1,[SELECT COUNT() FROM License_Agreement__c]); }
        RestRequest req = new RestRequest();
        req.requestURI = '/services/apexrest/lumina/delivery/' + a.Id;
        RestContext.request = req;
        System.assertEquals(false,LuminaDelivery.canRelease());
        req.addParameter('title','FILM-1');
        req.addParameter('territory','India');
        req.addParameter('channel','Streaming');
        System.assertEquals(true,LuminaDelivery.canRelease());
        req.addParameter('channel','Broadcast');
        System.assertEquals(false,LuminaDelivery.canRelease());
        a.Fee__c = 5;
        System.assert(!Database.update(a,false).isSuccess());
        System.assert(!Database.delete(a,false).isSuccess());
        System.assert(!Database.delete(r,false).isSuccess());
        Rights_Window__c w = new Rights_Window__c(Id=r.Rights_Window__c,Channel__c='Broadcast');
        System.assert(!Database.update(w,false).isSuccess());
        Test.startTest();
        System.enqueueJob(new LuminaRenewal());
        Test.stopTest();
        System.assertEquals(1,[SELECT COUNT() FROM Task WHERE Subject LIKE 'Review renewal%']);
        new LuminaRenewal().execute(null);
        System.assertEquals(1,[SELECT COUNT() FROM Task WHERE Subject LIKE 'Review renewal%']);
    }

    @IsTest static void rejectionAndInvalidTerms() {
        Licensing_Request__c r = LuminaTestData.draft();
        insert r;
        LuminaTestData.decide(r.Id,'Reject');
        LuminaDeskController.advance(r.Id,'Revise',null,null);
        r.Stage__c = 'Approved';
        System.assert(!Database.update(r,false).isSuccess(),'Direct approval blocked');
        r.Stage__c = 'Signed';
        System.assert(!Database.update(r,false).isSuccess());
        r.Stage__c = 'Rights Cleared';
        r.End_Date__c = Date.today().addDays(120);
        System.assert(!Database.update(r,false).isSuccess());
        r.Stage__c = 'Draft';
        r.Proposed_Fee__c = 0;
        System.assert(!Database.update(r,false).isSuccess());
        System.assert(!Database.insert(new License_Agreement__c(Licensing_Request__c=r.Id,
            Contract_Number__c='Fake',Effective_From__c=Date.today(),Effective_To__c=Date.today(),Fee__c=1),false).isSuccess());
    }

    @IsTest static void bulkReview() {
        Licensing_Request__c sample = LuminaTestData.draft();
        List<Licensing_Request__c> rows = new List<Licensing_Request__c>();
        for(Integer i=0;i<200;i++) rows.add(sample.clone());
        insert rows;
        Test.startTest();
        for(Licensing_Request__c r : rows) r.Stage__c='Rights Cleared';
        update rows;
        Test.stopTest();
        System.assertEquals(200,[SELECT COUNT() FROM Task WHERE Subject='Check source rights and pricing']);
        System.assertEquals(200,[SELECT COUNT() FROM Licensing_Request__c WHERE Stage__c='Rights Cleared' AND Due_Date__c != null]);
        rows[0].Proposed_Fee__c=1;
        System.assert(!Database.update(rows[0],false).isSuccess());
    }

    @IsTest static void nonExclusiveDealsCanOverlap() {
        Licensing_Request__c first = LuminaTestData.draft();
        first.Exclusive__c = false;
        Licensing_Request__c second = first.clone();
        insert new List<Licensing_Request__c>{first,second};
        LuminaTestData.decide(first.Id,'Approve');
        LuminaDeskController.advance(first.Id,'Sign','SHARED-01',Date.today());
        LuminaTestData.decide(second.Id,'Approve');
        LuminaDeskController.advance(second.Id,'Sign','SHARED-02',Date.today());
        System.assertEquals(2,[SELECT COUNT() FROM License_Agreement__c]);
    }

    @IsTest static void exclusiveRightsMustBeGranted() {
        Licensing_Request__c r = LuminaTestData.draft();
        update new Rights_Window__c(Id=r.Rights_Window__c,Exclusive_Allowed__c=false);
        insert r;
        r.Stage__c='Rights Cleared';
        Database.SaveResult result = Database.update(r,false);
        System.assert(!result.isSuccess());
        System.assert(result.getErrors()[0].getMessage().contains('source rights'));
    }

    @IsTest static void billingRoundsUp() {
        Licensing_Request__c r = LuminaTestData.draft();
        r.End_Date__c = r.Start_Date__c.addDays(30);
        insert r;
        Licensing_Request__c quote = [SELECT List_Fee__c,Discount__c FROM Licensing_Request__c WHERE Id=:r.Id];
        System.assertEquals(4000,quote.List_Fee__c);
        System.assertEquals(55,quote.Discount__c);
    }

    @IsTest static void withdrawnRequestStaysClosed() {
        Licensing_Request__c r = LuminaTestData.draft();
        insert r;
        r.Stage__c='Cancelled';
        r.Review_Notes__c='Release postponed';
        update r;
        System.assertEquals(1,[SELECT COUNT() FROM Task WHERE WhatId=:r.Id AND IsClosed=true]);
        r.Stage__c='Draft';
        System.assert(!Database.update(r,false).isSuccess());
    }

    @IsTest static void nightly() {
        Test.startTest();
        LuminaExpiry job = new LuminaExpiry();
        job.execute(null, new List<Licensing_Request__c>());
        job.execute((SchedulableContext)null);
        Test.stopTest();
        System.assertEquals(0,[SELECT COUNT() FROM Licensing_Request__c WHERE Stage__c='Expired']);
    }

    @IsTest static void restrictedUser() {
        User staff = new User(ProfileId=[SELECT Id FROM Profile WHERE Name='Minimum Access - Salesforce' LIMIT 1].Id,
            Alias='limited',LastName='Restricted',Email='limited@example.invalid',
            Username='limited'+System.now().getTime()+'@example.invalid',TimeZoneSidKey='Asia/Kolkata',
            LocaleSidKey='en_US',EmailEncodingKey='UTF-8',LanguageLocaleKey='en_US');
        insert staff;
        System.runAs(staff) {
            System.assert(!LuminaDeskController.isReviewer());
            System.assert(!Schema.sObjectType.Licensing_Request__c.fields.Review_Notes__c.isAccessible());
            try {
                LuminaDeskController.recent();
                System.assert(false,'Access must be denied');
            } catch(QueryException expected) { System.assertNotEquals(null,expected.getMessage()); }
        }
    }
    @IsTest static void licensingPersonas() {
        List<User> users = [SELECT Id,LastName FROM User WHERE Username LIKE 'licensing.%@example.invalid' AND IsActive=true];
        for (User staff : users) {
            System.runAs(staff) {
                if (staff.LastName=='Rights') {
                    System.assert(!Schema.sObjectType.Licensing_Request__c.fields.Review_Notes__c.isAccessible());
                    System.assert(Schema.sObjectType.Rights_Window__c.isCreateable());
                } else {
                    System.assertEquals(staff.LastName=='Coordinator',Schema.sObjectType.Licensing_Request__c.isCreateable());
                    System.assertEquals(staff.LastName=='Pricing',LuminaDeskController.isReviewer());
                    System.assertEquals(0,LuminaDeskController.recent().size());
                }
            }
        }
    }
}
