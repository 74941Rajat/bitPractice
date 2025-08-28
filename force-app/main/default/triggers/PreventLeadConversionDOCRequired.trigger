trigger PreventLeadConversionDOCRequired on Lead (before update) {
  Set<Id> leadIdsToCheck = new Set<Id>();

    // Collect leads that are being converted
    for (Lead lead : Trigger.new) {
        Lead oldLead = Trigger.oldMap.get(lead.Id);
        if (lead.IsConverted && !oldLead.IsConverted) {
            leadIdsToCheck.add(lead.Id);
        }
    }

    if (!leadIdsToCheck.isEmpty()) {
        // Map to track pending required docs per lead
        Map<Id, Integer> leadIdToPendingDocs = new Map<Id, Integer>();

        List<AggregateResult> results = [
            SELECT Lead_Prequalification__c leadId, COUNT(Id) docCount
            FROM Checklist_of_Document__c
            WHERE Lead_Prequalification__c IN :leadIdsToCheck
            AND Required__c = TRUE
            AND Submitted__c = FALSE
            GROUP BY Lead_Prequalification__c
        ];

        for (AggregateResult ar : results) {
            Id leadId = (Id) ar.get('leadId');
            Integer count = (Integer) ar.get('docCount');
            leadIdToPendingDocs.put(leadId, count);
        }

        for (Lead lead : Trigger.new) {
            if (
                leadIdsToCheck.contains(lead.Id) &&
                leadIdToPendingDocs.containsKey(lead.Id) &&
                leadIdToPendingDocs.get(lead.Id) > 0
            ) {
                lead.addError('Lead cannot be converted because some required documents have not been submitted.');
            }
        }
    }
}