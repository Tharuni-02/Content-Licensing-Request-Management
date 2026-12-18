@RestResource(urlMapping='/lumina/delivery/*')
global with sharing class LuminaDelivery {
    // A signed future licence must not release the asset early.
    @HttpGet
    global static Boolean canRelease() {
        String key = RestContext.request.requestURI.substringAfterLast('/');
        String territory = RestContext.request.params.get('territory');
        String channel = RestContext.request.params.get('channel');
        String title = RestContext.request.params.get('title');
        if (String.isBlank(key) || String.isBlank(territory) || String.isBlank(channel) || String.isBlank(title))
            return false;
        if (!Pattern.matches('[a-zA-Z0-9]{15}([a-zA-Z0-9]{3})?', key)) return false;
        String status = 'Signed';
        return [SELECT COUNT() FROM License_Agreement__c WHERE Id = :key
                AND Effective_From__c <= TODAY AND Effective_To__c >= TODAY
                AND Licensing_Request__r.Stage__c = :status
                AND Licensing_Request__r.Rights_Window__r.Territory__c = :territory
                AND Licensing_Request__r.Rights_Window__r.Channel__c = :channel
                AND Licensing_Request__r.Rights_Window__r.Media_Title__r.Catalogue_Code__c = :title
                AND Licensing_Request__r.Rights_Window__r.Media_Title__r.Available__c = true
                WITH USER_MODE] == 1;
    }
}
