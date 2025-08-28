trigger AddworkPackIndexsquen on Work_Package__c (before insert, before update) {

    if (TriggerBypassUtil.bypassTriggers) {
       System.debug('🚫 Trigger bypass active for Work_Package__c trigger.');
       return;
  }

    Set<Id> rateAnalysisIds = new Set<Id>();
    List<Work_Package__c> packagesForShuttering = new List<Work_Package__c>();
    Map<Id, Work_Package__c> oldMapForShuttering = new Map<Id, Work_Package__c>();

    for (Work_Package__c wp : Trigger.new) {
        if (wp.Rate_Analysis__c != null) {
            rateAnalysisIds.add(wp.Rate_Analysis__c);
        }

        if (Trigger.isUpdate) {
            Work_Package__c oldWp = Trigger.oldMap.get(wp.Id);

            if (oldWp != null && (wp.Shuttering__c != oldWp.Shuttering__c || wp.Shuttering_Percentage__c != oldWp.Shuttering_Percentage__c)) {
                packagesForShuttering.add(wp);
                oldMapForShuttering.put(wp.Id, oldWp);
            }
        }
    }
   

    // Collect Rate Analysis Ids from the new records
    for (Work_Package__c wr : Trigger.new) {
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
    if (Trigger.isBefore) {

        if (Trigger.isInsert && !rateAnalysisIds.isEmpty()) {
            AddworkPackIndexsquenHandler.handleIndex(Trigger.new, rateAnalysisIds);
        }

        if (Trigger.isUpdate && !packagesForShuttering.isEmpty() && !rateAnalysisIds.isEmpty()) {
            AddworkPackIndexsquenHandler.handleShuttering(packagesForShuttering, rateAnalysisIds, oldMapForShuttering);
        }

       // if (Trigger.isDelete) {
       //     AddworkPackIndexsquenHandler.handleDelete(Trigger.old);
       // }
    }
}