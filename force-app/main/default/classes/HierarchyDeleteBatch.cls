public class HierarchyDeleteBatch implements Database.Batchable<SObject>, Database.Stateful {
    private Id rateAnalysisId;

    public HierarchyDeleteBatch(Id rateAnalysisId) {
        this.rateAnalysisId = rateAnalysisId;
    }

    public Database.QueryLocator start(Database.BatchableContext bc) {
        // Query Work_Description records for this Rate Analysis
        return Database.getQueryLocator([
            SELECT Id, DExId__c, Rate_Analysis__c, Working_Category_TRN__c
            FROM Work_Description__c
            WHERE Rate_Analysis__c = :rateAnalysisId
        ]);
    }

    public void execute(Database.BatchableContext bc, List<Work_Description__c> scope) {
        Set<Id> workDescIds = new Set<Id>();
        for (Work_Description__c descn : scope) {
            if (descn.DExId__c != null) {
                workDescIds.add(descn.Id);
            }
        }

        if (!workDescIds.isEmpty()) {
            // Delete related Work Packages
            List<Work_Package__c> workPackagesToDelete = [
                SELECT Id 
                FROM Work_Package__c
                WHERE Rate_Analysis__c = :rateAnalysisId
                AND Work_Description__c IN :workDescIds
            ];

            if (!workPackagesToDelete.isEmpty()) {
                delete workPackagesToDelete;
            }

            // Delete Work Descriptions
            List<Work_Description__c> workDescToDelete = [SELECT Id FROM Work_Description__c WHERE Id IN :workDescIds];
            if (!workDescToDelete.isEmpty()) {
                delete workDescToDelete;
            }
        }
    }

    public void finish(Database.BatchableContext bc) {
        // Now delete junctions and categories after all descriptions & packages are deleted

        // Query Working_Category_TRN__c junctions for the Rate Analysis
        List<Working_Category_TRN__c> junctionsToDelete = [
            SELECT Id, Work_Category__c 
            FROM Working_Category_TRN__c
            WHERE Rate_Analysis__c = :rateAnalysisId
        ];
        list<Work_Item__c> woritemlist=[SELECT Id, Product__c, Rate_Analysis__c, Index__c FROM Work_Item__c WHERE Rate_Analysis__c= :rateAnalysisId];

        Set<Id> workCategoryIds = new Set<Id>();
        for (Working_Category_TRN__c jn : junctionsToDelete) {
            if (jn.Work_Category__c != null) {
                workCategoryIds.add(jn.Work_Category__c);
            }
        }
        
        if(!woritemlist.isEmpty()){
            delete woritemlist;
        }

        if (!junctionsToDelete.isEmpty()) {
            delete junctionsToDelete;
        }

        if (!workCategoryIds.isEmpty()) {
            List<Work_Category__c> categoriesToDelete = [
                SELECT Id FROM Work_Category__c WHERE Id IN :workCategoryIds
            ];

            if (!categoriesToDelete.isEmpty()) {
                delete categoriesToDelete;
            }
        }
        list<Work_Package__c>workpackage=[Select Id from Work_Package__c where Rate_Analysis__c=:rateAnalysisId];
        delete workpackage;
        list<Work_Description__c>workdes=[Select Id from Work_Description__c where Rate_Analysis__c=:rateAnalysisId];
        delete workdes;
        
    }
}