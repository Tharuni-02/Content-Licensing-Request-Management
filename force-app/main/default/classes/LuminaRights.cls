// Check all contracts, including deals hidden by private sharing.
public without sharing class LuminaRights {
    private static Boolean creating = false;
    public static Boolean issuing() { return creating; }

    public static void checkRequests(List<Licensing_Request__c> rows, Map<Id, Licensing_Request__c> prior) {
        Set<Id> windows = new Set<Id>();
        List<Licensing_Request__c> checks = new List<Licensing_Request__c>();
        for (Licensing_Request__c r : rows) {
            if (prior == null) {
                if (r.Stage__c == null) r.Stage__c = 'Draft';
                if (r.Stage__c != 'Draft') r.addError('Start with a draft.');
                if (r.Due_Date__c == null)
                    r.Due_Date__c = Date.today().addDays(Lumina_Policy__mdt.getInstance('Default').Review_Days__c.intValue());
                continue;
            }
            Licensing_Request__c old = prior.get(r.Id);
            String fromStage = old.Stage__c;
            String next = r.Stage__c;
            if (fromStage != 'Draft' && fromStage != 'Rejected' &&
                (old.Licensee__c != r.Licensee__c || old.Rights_Window__c != r.Rights_Window__c ||
                 old.Start_Date__c != r.Start_Date__c || old.End_Date__c != r.End_Date__c ||
                 old.Exclusive__c != r.Exclusive__c || old.Proposed_Fee__c != r.Proposed_Fee__c)) {
                r.addError('Return to draft before editing the approved terms.');
            }
            if ((fromStage == 'Signed' || fromStage == 'Expired') &&
                (old.Signed_On__c != r.Signed_On__c || old.Signed_Reference__c != r.Signed_Reference__c))
                r.addError('Signed contract details are permanent.');
            if (next == fromStage) continue;
            if (next == 'Signed' || next == 'Rights Cleared') {
                checks.add(r);
                windows.add(r.Rights_Window__c);
                if (next == 'Signed' && (fromStage != 'Approved' || String.isBlank(r.Signed_Reference__c) ||
                    r.Signed_On__c == null || r.Signed_On__c > Date.today()))
                    r.addError('Approval, a contract reference and a valid signature date are required.');
                if (next == 'Rights Cleared' && fromStage != 'Draft') r.addError('Clear rights from draft only.');
            } else if (next == 'Expired' && (fromStage != 'Signed' || r.End_Date__c >= Date.today())) {
                r.addError('The signed term has not ended.');
            } else if (fromStage == 'Signed' || fromStage == 'Expired' || fromStage == 'Cancelled') {
                r.addError('This deal is closed.');
            }
        }
        if (checks.isEmpty()) return;
        Map<Id,Rights_Window__c> byId = new Map<Id,Rights_Window__c>([
            SELECT Media_Title__c, Media_Title__r.Available__c, Channel__c, Territory__c,
                   Valid_From__c, Valid_To__c, Exclusive_Allowed__c
            FROM Rights_Window__c WHERE Id IN :windows FOR UPDATE
        ]);
        Set<Id> titles = new Set<Id>();
        for (Rights_Window__c w : byId.values()) titles.add(w.Media_Title__c);
        // Serialize signatures even when two windows refer to the same film.
        List<Media_Title__c> locked = [SELECT Id FROM Media_Title__c WHERE Id IN :titles FOR UPDATE];
        List<Licensing_Request__c> booked = [
            SELECT Rights_Window__r.Media_Title__c, Rights_Window__r.Channel__c,
                   Rights_Window__r.Territory__c, Exclusive__c, Start_Date__c, End_Date__c
            FROM Licensing_Request__c WHERE Stage__c = 'Signed' AND Rights_Window__r.Media_Title__c IN :titles
        ];
        for (Licensing_Request__c r : checks) {
            Rights_Window__c w = byId.get(r.Rights_Window__c);
            if (w == null || !w.Media_Title__r.Available__c || r.Start_Date__c < w.Valid_From__c ||
                r.End_Date__c > w.Valid_To__c || r.End_Date__c < Date.today() ||
                (r.Exclusive__c && !w.Exclusive_Allowed__c)) {
                r.addError('The source rights do not cover this request. Check availability, dates and exclusivity.');
                continue;
            }
            for (Licensing_Request__c b : booked) {
                Rights_Window__c other = b.Rights_Window__r;
                if (w.Media_Title__c == other.Media_Title__c && w.Channel__c == other.Channel__c &&
                    w.Territory__c == other.Territory__c && (r.Exclusive__c || b.Exclusive__c) &&
                    r.Start_Date__c <= b.End_Date__c && r.End_Date__c >= b.Start_Date__c) {
                    r.addError('An overlapping deal conflicts with exclusive rights.');
                    break;
                }
            }
            if (r.Stage__c == 'Signed' && !r.hasErrors()) {
                Licensing_Request__c copy = r.clone();
                copy.Rights_Window__r = w;
                booked.add(copy);
            }
        }
    }

    public static void createAgreements(List<Licensing_Request__c> rows, Map<Id,Licensing_Request__c> prior) {
        if (creating) return;
        List<License_Agreement__c> contracts = new List<License_Agreement__c>();
        for (Licensing_Request__c r : rows) {
            if (r.Stage__c == 'Signed' && prior.get(r.Id).Stage__c != 'Signed') {
                contracts.add(new License_Agreement__c(Licensing_Request__c=r.Id,
                    Contract_Number__c=r.Signed_Reference__c, Effective_From__c=r.Start_Date__c,
                    Effective_To__c=r.End_Date__c, Fee__c=r.Proposed_Fee__c));
            }
        }
        if (contracts.isEmpty()) return;
        creating = true;
        try { insert contracts; } finally { creating = false; }
    }
}
