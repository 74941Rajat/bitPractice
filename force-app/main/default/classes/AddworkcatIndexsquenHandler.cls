public class AddworkcatIndexsquenHandler {
    public static void handleIndex(List<Working_Category_TRN__c> catlist,set<Id>RateId) {
        Decimal maxIndex = 0;
      
        // Fetch max Index__c from all related objects
        AggregateResult[] res1 = [SELECT MAX(Index__c) maxIdx FROM Working_Category_TRN__c WHERE Rate_Analysis__c =:RateId];
        AggregateResult[] res2 = [SELECT MAX(Index__c) maxIdx FROM Work_Package__c WHERE Rate_Analysis__c =:RateId];
        AggregateResult[] res3 = [SELECT MAX(Index__c) maxIdx FROM Work_Description__c WHERE Rate_Analysis__c =:RateId];
        AggregateResult[] res4 = [SELECT MAX(Index__c) maxIdx FROM Work_Item__c WHERE Rate_Analysis__c =:RateId];

        List<Decimal> allMax = new List<Decimal>{
            (Decimal) res1[0].get('maxIdx'),
            (Decimal) res2[0].get('maxIdx'),
            (Decimal) res3[0].get('maxIdx'),
            (Decimal) res4[0].get('maxIdx')
        };

        // Determine the highest index value
        for (Decimal idx : allMax) {
            if (idx != null && idx > maxIndex) {
                maxIndex = idx;
            }
        }

        // Split maxIndex into whole and decimal parts
        String[] parts = String.valueOf(maxIndex).split('\\.');
        Integer wholePart = Integer.valueOf(parts[0]); // Convert string to Integer
        String decimalPart = (parts.size() > 1) ? parts[1] : '00';

        // Assign new Index__c to each new record
        for (Working_Category_TRN__c newcat : catlist) {
            if(newcat.Rate_Analysis__r.IsCopy__c==false){
                 wholePart += 1;
            newcat.Index__c = Decimal.valueOf(wholePart);
            }
           
        }
    }
}