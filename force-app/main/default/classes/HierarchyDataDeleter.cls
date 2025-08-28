public with sharing class HierarchyDataDeleter {
    @AuraEnabled
    public static void deleteHierarchy(Id rateAnalysisId) {
        // Step 1: Validate if any Work_Item__c is associated with a User
        // List<Work_Item__c> conflictingItems = [
        //     SELECT Id
        //     FROM Work_Item__c
        //     WHERE Work_Package__r.Rate_Analysis__c = :rateAnalysisId
        //     AND OwnerId != null
        //     LIMIT 1
        // ];

        // if (!conflictingItems.isEmpty()){
             
        //             throw new AuraHandledException('Deletion blocked: One or more Work Items are assigned to a Packages.');
                
            
        //     // Stop and inform UI
           
        // }

        // Step 2: Delete Import Data
        List<importDataHandler__c> listHierarchy = [
            SELECT Id FROM importDataHandler__c WHERE Rate_Analysis__c = :rateAnalysisId
        ];
        delete listHierarchy;

        // Step 3: Execute Batch (only if validation passed)
       Database.executeBatch(new HierarchyDeleteBatch(rateAnalysisId), 200);
    }
}