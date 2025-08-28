trigger addworkDescIndexsquen on Work_Description__c (before insert,before update,after Insert) {
Set<Id> rateAnalysisIds = new Set<Id>();
    List<Work_Description__c> packagesForShuttering = new List<Work_Description__c>();
    Map<Id, Work_Description__c> oldMapForShuttering = new Map<Id, Work_Description__c>();

    for (Work_Description__c wp : Trigger.new) {

        if (wp.Rate_Analysis__c != null) {
            rateAnalysisIds.add(wp.Rate_Analysis__c);
        }

        if (Trigger.isUpdate) {
            Work_Description__c oldWp = Trigger.oldMap.get(wp.Id);

            if (oldWp != null && (wp.Shuttering__c != oldWp.Shuttering__c || wp.Shuttering_Percentage__c != oldWp.Shuttering_Percentage__c)) {
                packagesForShuttering.add(wp);
                oldMapForShuttering.put(wp.Id, oldWp);
            }
        }
    }

    if (rateAnalysisIds.isEmpty()) return;

    Boolean shouldSkip = true;
    for (Id rateId : rateAnalysisIds) {
        if (!bypassTrigger.shouldBypass(rateId)) {
            shouldSkip = false;
            break;
        }
    }

    if (shouldSkip) {
        System.debug('🚫 Skipping Work_Description__c trigger due to bypass context.');
        return;
    }
    if(trigger.isbefore){
    if (Trigger.isInsert) {
        AddworkDescIndexsquenHandler.handleIndex(Trigger.new, rateAnalysisIds);
    }

    if (Trigger.isUpdate && !packagesForShuttering.isEmpty()) {
        AddworkDescIndexsquenHandler.handleShuttering(packagesForShuttering, rateAnalysisIds, oldMapForShuttering);
    }
    }
    
    if(trigger.isAfter&&trigger.IsInsert){
       Id RateId;
       for(Work_Description__c wd:trigger.new){
            if(wd.Quantity__c!=null){
               RateId=wd.Rate_Analysis__c;
       }
       }
      createBlankpackfordecscontsQunfun.createnull(RateId);
   }
     if(trigger.isAfter&&trigger.IsUpdate){
       Id RateId;
       for(Work_Description__c wd:trigger.new){
            if(wd.Quantity__c!=null){
               RateId=wd.Rate_Analysis__c;
       }
           createBlankpackfordecscontsQunfun.createNullUpadate(RateId); 
   }
         
        
}
}