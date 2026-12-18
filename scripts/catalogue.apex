List<Media_Title__c> films = new List<Media_Title__c>{
    new Media_Title__c(Name='Monsoon Letters',Catalogue_Code__c='LM-F01',Genre__c='Film',Monthly_Rate__c=25000,Available__c=true),
    new Media_Title__c(Name='The Last Mangroves',Catalogue_Code__c='LM-D02',Genre__c='Documentary',Monthly_Rate__c=10000,Available__c=true),
    new Media_Title__c(Name='Midnight Local',Catalogue_Code__c='LM-S03',Genre__c='Series',Monthly_Rate__c=40000,Available__c=true)
};
upsert films Catalogue_Code__c;
List<Rights_Window__c> windows = new List<Rights_Window__c>();
Set<String> sources = new Set<String>();
for(Rights_Window__c w : [SELECT Source_Contract__c FROM Rights_Window__c WHERE Media_Title__c IN :films]) sources.add(w.Source_Contract__c);
for(Media_Title__c film : films) {
    for(String market : new List<String>{'India','UK'}) {
        String key = film.Catalogue_Code__c + '-' + market;
        if(!sources.contains(key)) windows.add(new Rights_Window__c(Media_Title__c=film.Id,
            Source_Contract__c=key, Territory__c=market, Exclusive_Allowed__c=market=='India',
            Channel__c=market=='India'?'Streaming':'Broadcast',
            Valid_From__c=Date.today().addDays(-60),Valid_To__c=Date.today().addDays(730)));
    }
}
insert windows;
Set<String> clients = new Set<String>{'Lumina Demo - Starling TV','Lumina Demo - Coastline Play','Lumina Demo - Arc Cinema'};
for(Account a : [SELECT Name FROM Account WHERE Name IN :clients]) clients.remove(a.Name);
List<Account> accounts = new List<Account>();
for(String client : clients) accounts.add(new Account(Name=client));
insert accounts;
System.debug('Titles='+films.size()+', new windows='+windows.size()+', new accounts='+accounts.size());
