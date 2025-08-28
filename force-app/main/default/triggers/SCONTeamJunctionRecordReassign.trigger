trigger SCONTeamJunctionRecordReassign on Lead (after update) {
    List<Opportunity_Team__c> updateRecords = new List<Opportunity_Team__c>();

    for (Lead ld : Trigger.new) {
        if (ld.IsConverted && ld.ConvertedOpportunityId != null) {
            List<Opportunity_Team__c> junctionRecords = [
                SELECT Id, Opportunity_Tender__c, Lead_Prequalification__c
                FROM Opportunity_Team__c
                WHERE Lead_Prequalification__c = :ld.Id
            ];
            
            for (Opportunity_Team__c record : junctionRecords) {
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