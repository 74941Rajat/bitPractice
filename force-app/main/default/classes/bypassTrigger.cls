public class bypassTrigger {
    // Static set to hold Rate Analysis Ids for which trigger logic should be bypassed
    public static Set<Id> idsToBypass = new Set<Id>();

    // Call this method before cloning to flag records for trigger bypass
    public static void passtrigger(Set<Id> rateAnalysisIds) {
        if (rateAnalysisIds != null) {
            idsToBypass.addAll(rateAnalysisIds);
        }
    }

    // Check if a specific Rate Analysis record should bypass trigger logic
    public static Boolean shouldBypass(Id rateAnalysisId) {
        return idsToBypass.contains(rateAnalysisId);
    }

    // This method is called at the end of cloning to reset the flag on the actual records
    public static void runtrigger(Set<Id> rateAnalysisIds) {
        if (rateAnalysisIds == null || rateAnalysisIds.isEmpty()) return;

        List<Rate_Analysis__c> rateList = [
            SELECT Id, IsCopy__c 
            FROM Rate_Analysis__c 
            WHERE Id IN :rateAnalysisIds AND IsCopy__c = true
        ];

        for (Rate_Analysis__c rate : rateList) {
            rate.IsCopy__c = false;
        }

        if (!rateList.isEmpty()) {
            update rateList;
        }
    }

    // This method is called at the beginning of cloning to mark records for bypass
    public static void passtrigger1(Set<Id> rateAnalysisIds) {
        if (rateAnalysisIds == null || rateAnalysisIds.isEmpty()) return;

        List<Rate_Analysis__c> rateList = [
            SELECT Id, IsCopy__c 
            FROM Rate_Analysis__c 
            WHERE Id IN :rateAnalysisIds
        ];

        for (Rate_Analysis__c rate : rateList) {
            rate.IsCopy__c = true;
        }

        if (!rateList.isEmpty()) {
            update rateList;
        }
    }

    // Optional: Call this to manually clear the bypassed IDs
    public static void clearBypass() {
        idsToBypass.clear();
    }
}