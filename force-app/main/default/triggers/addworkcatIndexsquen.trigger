trigger addworkcatIndexsquen on Working_Category_TRN__c (before insert) {
    Set<Id> rateAnalysisIds = new Set<Id>();

    // Collect Rate Analysis Ids from the new records
    for (Working_Category_TRN__c wr : Trigger.new) {
        if (wr.Rate_Analysis__c != null) {
            rateAnalysisIds.add(wr.Rate_Analysis__c);
        }
    }

    // Check if any of the Rate Analysis records are flagged for bypass
    Boolean shouldSkip = true;
    for (Id rateId : rateAnalysisIds) {
        if (!bypassTrigger.shouldBypass(rateId)) {
            shouldSkip = false;
            break;
        }
    }

    // 🚫 Skip trigger logic if bypassing is active for all Rate Analysis IDs
    if (shouldSkip) {
        System.debug('🚫 Skipping Working_Category_TRN__c trigger due to bypass context.');
        return;
    }

    // ✅ Proceed with actual logic
    bypassTrigger.runtrigger(rateAnalysisIds);
    AddworkcatIndexsquenHandler.handleIndex(Trigger.new, rateAnalysisIds);
}