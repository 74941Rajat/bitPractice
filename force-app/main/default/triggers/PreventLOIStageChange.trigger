trigger PreventLOIStageChange on Opportunity (before update) {
    Set<Id> oppIdsToCheck = new Set<Id>();
    Map<Id, String> oppIdToNewStage = new Map<Id, String>();

    // Stages where checklist verification is mandatory
    Set<String> restrictedStages = new Set<String>{
        'LOI Received/BOQ Approved',
        'BOQ Revisions',
        'BOQ submitted to customer'
    };

    for (Opportunity opp : Trigger.new) {
        Opportunity oldOpp = Trigger.oldMap.get(opp.Id);
        
        // Only act if stage is changing to one of the restricted stages
        if (
            restrictedStages.contains(opp.StageName) &&
            opp.StageName != oldOpp.StageName
        ) {
            oppIdsToCheck.add(opp.Id);
            oppIdToNewStage.put(opp.Id, opp.StageName); // Preserve the intent
        }
    }

    if (!oppIdsToCheck.isEmpty()) {
        Map<Id, Integer> oppIdToPendingDocs = new Map<Id, Integer>();

        List<AggregateResult> results = [
            SELECT Opportunity_Tender__c opptyId, COUNT(Id) docCount
            FROM Checklist_of_Document__c
            WHERE Opportunity_Tender__c IN :oppIdsToCheck
            AND Required__c = TRUE
            AND Submitted__c = FALSE
            GROUP BY Opportunity_Tender__c
        ];

        for (AggregateResult ar : results) {
            Id oppId = (Id) ar.get('opptyId');
            Integer count = (Integer) ar.get('docCount');
            oppIdToPendingDocs.put(oppId, count);
        }

        for (Opportunity opp : Trigger.new) {
            if (
                oppIdToNewStage.containsKey(opp.Id) &&
                oppIdToPendingDocs.containsKey(opp.Id) &&
                oppIdToPendingDocs.get(opp.Id) > 0
            ) {
                String requestedStage = oppIdToNewStage.get(opp.Id);
                opp.StageName.addError(
                    'All required documents must be submitted before changing the Stage to "' + requestedStage + '".'
                );
            }
        }
    }
}