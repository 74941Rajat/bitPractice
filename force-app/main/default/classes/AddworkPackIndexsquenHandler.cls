public class AddworkPackIndexsquenHandler {

    public static void handleIndex(List<Work_Package__c> packList, Set<Id> rateIds) {

        Set<Id> workDescIds = new Set<Id>();
        for (Work_Package__c wp : packList) {
            if (wp.Work_Description__c != null) {
                workDescIds.add(wp.Work_Description__c);
            }
        }

        Decimal maxPackageIndex = 0;
        if (!workDescIds.isEmpty() && !rateIds.isEmpty()) {
            AggregateResult[] results = [
                SELECT MAX(Index__c) maxIdx
                FROM Work_Package__c
                WHERE Work_Description__c IN :workDescIds
                AND Rate_Analysis__c IN :rateIds
            ];
            maxPackageIndex = (results.isEmpty() || results[0].get('maxIdx') == null) ? 0 : (Decimal) results[0].get('maxIdx');
        }

        Map<Id, Work_Description__c> workDescMap = new Map<Id, Work_Description__c>(
            [SELECT Id, Index__c, Work_Descriptions__c, Shuttering__c FROM Work_Description__c WHERE Id IN :workDescIds]
        );

        for (Work_Package__c wp : packList) {
            Work_Description__c workDesc = workDescMap.get(wp.Work_Description__c);
            if (workDesc == null) continue;

           // if (workDesc.Shuttering__c == true) {
           //     wp.addError('You cannot add Work Package values because Shuttering is enabled on the related Work Description.');
           //     continue;
           // }

            Decimal descIndex = workDesc.Index__c != null ? workDesc.Index__c : 0;
            String descText = workDesc.Work_Descriptions__c != null ? workDesc.Work_Descriptions__c : '';

            wp.Index__c = (maxPackageIndex > 0) ? maxPackageIndex + 0.0001 : descIndex + 0.0001;
            wp.Related_Work_Descriptions__c = descText;
        }
    }

    public static void handleShuttering(List<Work_Package__c> packList, Set<Id> rateIds, Map<Id, Work_Package__c> oldMap) {

        if (packList.isEmpty() || rateIds.isEmpty()) return;

        Set<Id> workDescIds = new Set<Id>();
        for (Work_Package__c wp : packList) {
            if (wp.Work_Description__c != null) {
                workDescIds.add(wp.Work_Description__c);
            }
        }

        Map<Id, Boolean> workDescIdToShutteringMap = new Map<Id, Boolean>();
        if (!workDescIds.isEmpty()) {
            for (Work_Description__c workDesc : [
                SELECT Id, Shuttering__c
                FROM Work_Description__c
                WHERE Id IN :workDescIds
            ]) {
                workDescIdToShutteringMap.put(workDesc.Id, workDesc.Shuttering__c);
            }
        }

        Map<Id, Id> rateIdToShutteringIdMap = new Map<Id, Id>();
        for (Rate_Analysis__c ra : [
            SELECT Id, Shuttering__c
            FROM Rate_Analysis__c
            WHERE Id IN :rateIds AND Shuttering__c != null
        ]) {
            rateIdToShutteringIdMap.put(ra.Id, ra.Shuttering__c);
        }

        Set<Id> shutteringIds = new Set<Id>(rateIdToShutteringIdMap.values());
        Map<Id, Decimal> shutteringIdToRateMap = new Map<Id, Decimal>();

        if (!shutteringIds.isEmpty()) {
            for (Shuttering__c shut : [
                SELECT Id, Total_rate_material_labour__c
                FROM Shuttering__c
                WHERE Id IN :shutteringIds
            ]) {
                shutteringIdToRateMap.put(shut.Id, shut.Total_rate_material_labour__c);
            }
        }

        for (Work_Package__c wp : packList) {

          //  if (workDescIdToShutteringMap.containsKey(wp.Work_Description__c) &&
             //   workDescIdToShutteringMap.get(wp.Work_Description__c) == true) {

           //     wp.addError('You cannot update this Work Package because the related Work Description has Shuttering enabled.');
           //     continue;
           // }

            Work_Package__c oldWp = oldMap.get(wp.Id);
            if (oldWp == null) continue;

            Id shutteringId = rateIdToShutteringIdMap.get(wp.Rate_Analysis__c);
            if (shutteringId == null) continue;

            Decimal totalRate = shutteringIdToRateMap.get(shutteringId);
            if (totalRate == null) continue;

            Decimal oldPercentage = oldWp.Shuttering_Percentage__c != null ? oldWp.Shuttering_Percentage__c : 0;
            Decimal newPercentage = wp.Shuttering_Percentage__c != null ? wp.Shuttering_Percentage__c : 0;

            Decimal oldFinalRate = totalRate * oldPercentage / 100;
            Decimal newFinalRate = totalRate * newPercentage / 100;

            if (oldWp.Shuttering__c == true && wp.Shuttering__c == false) {
                wp.Final_Rate_Items_with_OHP__c = safeSubtract(wp.Final_Rate_Items_with_OHP__c, oldFinalRate);
                wp.Final_Rate_Items_without_OHP__c = safeSubtract(wp.Final_Rate_Items_without_OHP__c, oldFinalRate);
                
            } else if (oldWp.Shuttering__c == false && wp.Shuttering__c == true) {
                wp.Final_Rate_Items_with_OHP__c = safeAdd(wp.Final_Rate_Items_with_OHP__c, newFinalRate);
                wp.Final_Rate_Items_without_OHP__c = safeAdd(wp.Final_Rate_Items_without_OHP__c, newFinalRate);
            } else if (wp.Shuttering__c == true && oldPercentage != newPercentage) {
                Decimal diff = newFinalRate - oldFinalRate;
                wp.Final_Rate_Items_with_OHP__c = safeAdd(wp.Final_Rate_Items_with_OHP__c, diff);
                wp.Final_Rate_Items_without_OHP__c = safeAdd(wp.Final_Rate_Items_without_OHP__c, diff);
            }
        }
    }

    /*
    public static void handleDelete(List<Work_Package__c> packageList) {

        if (packageList == null || packageList.isEmpty()) return;

        Set<Id> workDescIds = new Set<Id>();
        for (Work_Package__c wp : packageList) {
            if (wp.Work_Description__c != null) {
                workDescIds.add(wp.Work_Description__c);
            }
        }

        if (workDescIds.isEmpty()) return;

        Map<Id, Boolean> workDescIdToShutteringMap = new Map<Id, Boolean>();
        for (Work_Description__c workDesc : [
            SELECT Id, Shuttering__c
            FROM Work_Description__c
            WHERE Id IN :workDescIds
        ]) {
            workDescIdToShutteringMap.put(workDesc.Id, workDesc.Shuttering__c);
        }

        for (Work_Package__c wp : packageList) {
            if (workDescIdToShutteringMap.containsKey(wp.Work_Description__c) &&
                workDescIdToShutteringMap.get(wp.Work_Description__c) == true) {

                wp.addError('You cannot delete this Work Package because the related Work Description has Shuttering enabled.');
            }
        }
    }
*/
    private static Decimal safeAdd(Decimal baseValue, Decimal valueToAdd) {
        return (baseValue == null ? 0 : baseValue) + (valueToAdd == null ? 0 : valueToAdd);
    }

    private static Decimal safeSubtract(Decimal baseValue, Decimal valueToSubtract) {
        return (baseValue == null ? 0 : baseValue) - (valueToSubtract == null ? 0 : valueToSubtract);
    }
}