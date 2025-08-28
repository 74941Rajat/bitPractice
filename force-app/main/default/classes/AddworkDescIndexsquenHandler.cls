public class AddworkDescIndexsquenHandler {
    public static void handleIndex(List<Work_Description__c> deslist, Set<Id> RateId) {
        // Collect all Work Category Ids
        Set<Id> catId = new Set<Id>();
        Id rateanylisisId;
        for (Work_Description__c wd : deslist) {
            catId.add(wd.Working_Category_TRN__c);
            rateanylisisId=wd.Rate_Analysis__c;
        }

        // Get max Work Description Index
        AggregateResult[] res3 = [
            SELECT MAX(Index__c) maxIdx 
            FROM Work_Description__c 
            WHERE Rate_Analysis__c IN :RateId 
            AND Working_Category_TRN__c IN :catId
        ];
        Decimal maxDesIndex = (res3.isEmpty() || res3[0].get('maxIdx') == null) ? 0 : (Decimal)res3[0].get('maxIdx');

        // Get Work Category indexes in a map
        Map<Id, Decimal> catIndexMap = new Map<Id, Decimal>();
        for (Working_Category_TRN__c wt : [
            SELECT Id, Index__c 
            FROM Working_Category_TRN__c 
            WHERE Id IN :catId
        ]) {
            catIndexMap.put(wt.Id, wt.Index__c);
        }

        // Get Work Descriptions with max index
        Set<Id> maxWDIds = new Set<Id>();
        for (Work_Description__c wd : [
            SELECT Id 
            FROM Work_Description__c 
            WHERE Rate_Analysis__c IN :RateId 
            AND Index__c = :maxDesIndex
        ]) {
            maxWDIds.add(wd.Id);
        }

        // Get max Work Package Index
        AggregateResult[] res2 = [
            SELECT MAX(Index__c) maxIdx 
            FROM Work_Package__c 
            WHERE Rate_Analysis__c IN :RateId 
            AND Work_Description__c IN :maxWDIds
        ];
        Decimal maxPacIndex = (res2.isEmpty() || res2[0].get('maxIdx') == null) ? 0 : (Decimal)res2[0].get('maxIdx');

        // Parse maxDesIndex
        String[] desParts = String.valueOf(maxDesIndex).split('\\.');
        Decimal wholePartDes = Decimal.valueOf(desParts[0]);
        String decimalPartDes = (desParts.size() > 1) ? desParts[1] : '00';
        Decimal decimalPartValue = Decimal.valueOf(decimalPartDes);

        // Parse maxPacIndex
        String[] packParts = String.valueOf(maxPacIndex).split('\\.');
        Decimal wholePartPack = Decimal.valueOf(packParts[0]);

        // Assign Index__c to each Work Description
        for (Work_Description__c wd : deslist) {
            Decimal workCatIndex = catIndexMap.get(wd.Working_Category_TRN__c);

            if (wholePartPack == 0 && wholePartDes == 0 && decimalPartValue == 0) {
                // First Work Description & no Work Package yet
                wd.Index__c = workCatIndex + 0.01;
            } else if (wholePartPack != 0) {
                // Work Package exists → continue from it
                wd.Index__c = wholePartPack + decimalPartValue + 0.01;
            } else {
                // Fallback to max Work Description index
                wd.Index__c = maxDesIndex + 0.01;
            }
        }
       
    }
    
    
      // --------------------------------------------
    // Handle Shuttering Rate Adjustments on Update
    // --------------------------------------------
    public static void handleShuttering(List<Work_Description__c> packList, Set<Id> rateIds, Map<Id, Work_Description__c> oldMap) {

        if (packList.isEmpty() || rateIds.isEmpty()) return;

        // Step 1: Fetch Rate Analysis to Shuttering__c mapping
        Map<Id, Id> rateIdToShutteringIdMap = new Map<Id, Id>();
        for (Rate_Analysis__c ra : [
            SELECT Id, Shuttering__c
            FROM Rate_Analysis__c
            WHERE Id IN :rateIds AND Shuttering__c != null
        ]) {
            rateIdToShutteringIdMap.put(ra.Id, ra.Shuttering__c);
        }
        if (rateIdToShutteringIdMap.isEmpty()) return;

        // Step 2: Fetch Shuttering rates
        Set<Id> shutteringIds = new Set<Id>(rateIdToShutteringIdMap.values());
        Map<Id, Decimal> shutteringIdToRateMap = new Map<Id, Decimal>();

        for (Shuttering__c shut : [
            SELECT Id, Total_rate_material_labour__c
            FROM Shuttering__c
            WHERE Id IN :shutteringIds
        ]) {
            shutteringIdToRateMap.put(shut.Id, shut.Total_rate_material_labour__c);
        }

        // Step 3: Adjust rates based on field changes
        for (Work_Description__c wp : packList) {

            Work_Description__c oldWp = oldMap.get(wp.Id);
            if (oldWp == null) continue;

            Id shutteringId = rateIdToShutteringIdMap.get(wp.Rate_Analysis__c);
            Decimal totalRate = shutteringIdToRateMap.get(shutteringId);

            if (shutteringId == null || totalRate == null) continue;

            Decimal oldFinalRate = totalRate * ((oldWp.Shuttering_Percentage__c != null) ? oldWp.Shuttering_Percentage__c : 0) / 100;
            Decimal newFinalRate = totalRate * ((wp.Shuttering_Percentage__c != null) ? wp.Shuttering_Percentage__c : 0) / 100;
            

            // Case 1: Shuttering turned OFF → subtract oldFinalRate
            if (oldWp.Shuttering__c == true && wp.Shuttering__c == false) {
                wp.Final_Rate_With_OHP__c = safeSubtract(wp.Final_Rate_With_OHP__c, oldFinalRate);
                wp.Final_Rate_Without_OHP__c = safeSubtract(wp.Final_Rate_Without_OHP__c, oldFinalRate);
                
            }
            // Case 2: Shuttering turned ON → add newFinalRate
            else if (oldWp.Shuttering__c == false && wp.Shuttering__c == true) {
                wp.Final_Rate_With_OHP__c = safeAdd(wp.Final_Rate_With_OHP__c, newFinalRate);
                wp.Final_Rate_Without_OHP__c = safeAdd(wp.Final_Rate_Without_OHP__c, newFinalRate);
            }
            // Case 3: Still ON, but percentage changed → apply difference
            else if (wp.Shuttering__c == true && oldWp.Shuttering_Percentage__c != wp.Shuttering_Percentage__c) {
                Decimal diff = newFinalRate - oldFinalRate;
                wp.Final_Rate_With_OHP__c = safeAdd(wp.Final_Rate_With_OHP__c, diff);
                wp.Final_Rate_Without_OHP__c = safeAdd(wp.Final_Rate_Without_OHP__c, diff);
            }
        }
    }

    // --------------------------
    // Helper Methods for Null-Safe Math
    // --------------------------
    private static Decimal safeAdd(Decimal baseValue, Decimal valueToAdd) {
        return (baseValue == null ? 0 : baseValue) + (valueToAdd == null ? 0 : valueToAdd);
    }

    private static Decimal safeSubtract(Decimal baseValue, Decimal valueToSubtract) {
        return (baseValue == null ? 0 : baseValue) - (valueToSubtract == null ? 0 : valueToSubtract);
    }
}