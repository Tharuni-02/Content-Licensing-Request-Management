@IsTest
public class LuminaTestData {
    public static Licensing_Request__c draft() {
        Account client = new Account(Name='Test Broadcaster');
        insert client;
        Media_Title__c film = new Media_Title__c(Name='Ocean Roads', Catalogue_Code__c='FILM-1',
            Monthly_Rate__c=1000, Genre__c='Film', Available__c=true);
        insert film;
        Rights_Window__c window = new Rights_Window__c(Media_Title__c=film.Id, Territory__c='India',
            Channel__c='Streaming', Valid_From__c=Date.today().addDays(-90), Valid_To__c=Date.today().addDays(90),
            Exclusive_Allowed__c=true, Source_Contract__c='Original-1');
        insert window;
        return new Licensing_Request__c(Licensee__c=client.Id, Rights_Window__c=window.Id,
            Stage__c='Draft', Start_Date__c=Date.today(), End_Date__c=Date.today().addDays(29),
            Exclusive__c=true, Proposed_Fee__c=1800);
    }
    public static void decide(Id requestId, String decision) {
        LuminaDeskController.advance(requestId,'Check rights',null,null);
        LuminaDeskController.advance(requestId,'Submit',null,null);
        LuminaDeskController.review(requestId,decision,'Test price decision');
    }
}
