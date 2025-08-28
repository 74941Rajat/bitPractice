trigger WorkDescriptionTrigger on Work_Description__c (before update) {
    
    Set<Id> rateAnalysisIds = new Set<Id>();
 
    for (Work_Description__c wr : Trigger.new) {
        if (wr.Rate_Analysis__c != null) {
            rateAnalysisIds.add(wr.Rate_Analysis__c);
        }
    }
 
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
 
    bypassTrigger.runtrigger(rateAnalysisIds);

    for (Work_Description__c wd : Trigger.new) {
    
        
        if(wd.Quantity__c!=null){
            
           Decimal finalRateWithoutOHP = (wd.Final_Rate_Without_OHP3__c == null) ? 0 : wd.Final_Rate_Without_OHP3__c;
            Decimal finalRateWithOHP = (wd.Final_Rate_With_OHP3__c == null) ? 0 : wd.Final_Rate_With_OHP3__c;
            system.debug(finalRateWithoutOHP);
            wd.Amount_of_Description_Without_OHP_1__c = wd.Quantity__c * finalRateWithoutOHP;
            wd.Amount_of_Description_With_OHP_1__c = wd.Quantity__c * finalRateWithOHP;
            system.debug( wd.Amount_of_Description_Without_OHP_1__c); 
            system.debug( wd.Amount_of_Description_With_OHP_1__c); 
         
        }
           
            
    }
}