Trigger DocChecklistReassignJunction on Lead (after update) {
    List<Checklist_of_Document__c> updateRecords = new List<Checklist_of_Document__c>();

    for (Lead ld : Trigger.new) {
        if (ld.IsConverted && ld.ConvertedOpportunityId != null) {
            List<Checklist_of_Document__c> junctionRecords = [
                SELECT Id, Opportunity_Tender__c, Lead_Prequalification__c
                FROM Checklist_of_Document__c
                WHERE Lead_Prequalification__c = :ld.Id
            ];
            for (Checklist_of_Document__c record : junctionRecords) {
                record.Opportunity_Tender__c = ld.ConvertedOpportunityId; // Add Opportunity reference
                // Do NOT clear Lead__c to maintain the association
                updateRecords.add(record);
                
            }
        }
    }
    if (!updateRecords.isEmpty()) {
        update updateRecords; // Update existing records
    }
}