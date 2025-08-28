trigger ReassignJunctionRecords on Lead (after update) {
    List<Project_Service_Consultant__c> updateRecords = new List<Project_Service_Consultant__c>();

    for (Lead ld : Trigger.new) {
        if (ld.IsConverted && ld.ConvertedOpportunityId != null) {
            List<Project_Service_Consultant__c> junctionRecords = [
                SELECT Id, Opportunity__c, Lead__c
                FROM Project_Service_Consultant__c
                WHERE Lead__c = :ld.Id
            ];
            
            for (Project_Service_Consultant__c record : junctionRecords) {
                record.Opportunity__c = ld.ConvertedOpportunityId; // Add Opportunity reference
                // Do NOT clear Lead__c to maintain the association
                updateRecords.add(record);
            }
        }
    }
    if (!updateRecords.isEmpty()) {
        update updateRecords; // Update existing records
    }
}