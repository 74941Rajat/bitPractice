public with sharing class importdataByobject {

    @AuraEnabled
    public static List<String> loadCSVData(String documentId) {
        try {
            if (String.isEmpty(documentId)) {
                throw new AuraHandledException('Document ID cannot be null');
            }

            ContentVersion cv = [
                SELECT VersionData 
                FROM ContentVersion 
                WHERE ContentDocumentId = :documentId 
                LIMIT 1
            ];

            // Correct way to convert Blob to String in Apex
            String csvContent = cv.VersionData.toString();
            return csvContent.split('\n');
        } catch (Exception e) {
            throw new AuraHandledException('Error loading CSV: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static void importData(List<importDataHandler__c> compositeList,Id parentBatchId) {
        try {
            if (compositeList.isEmpty()) {
                throw new AuraHandledException('No data to import');
            }
            insert compositeList;
            Database.executeBatch(new HierarchyImportBatch(parentBatchId), 200);
            
        } catch (Exception e) {
            throw new AuraHandledException('Error importing data: ' + e.getMessage());
        }
       
    }

    public static void reclearimportdataHandler(Id parentBatchId){
        List<importDataHandler__c> listHierarchy = [
            SELECT Id FROM importDataHandler__c WHERE Rate_Analysis__c = :parentBatchId
        ];
        delete listHierarchy;
    }
}