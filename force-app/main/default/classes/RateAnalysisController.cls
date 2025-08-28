public with sharing class RateAnalysisController {
    
    @AuraEnabled(cacheable=true)
    public static List<Rate_Analysis__c> getRateAnalysis(String searchKey) {
        return [
            SELECT Id, Name, CreatedDate, IsMaster__c
            FROM Rate_Analysis__c
            WHERE Name LIKE :('%' + searchKey + '%')
        ];
    }

    @AuraEnabled(cacheable=true)
    public static List<Working_Category_TRN__c> getWorkCategories(Id rateId, String searchKey) {
        return [
            SELECT Id, Work_Category__c, Category_on_Tender__c, ExId__c
            FROM Working_Category_TRN__c
            WHERE Rate_Analysis__c = :rateId
              AND (Category_on_Tender__c LIKE :('%' + searchKey + '%') OR ExId__c LIKE :('%' + searchKey + '%'))
        ];
    }

    @AuraEnabled(cacheable=true)
    public static List<Work_Description__c> getWorkDescriptions(Id workCatId, String searchKey) {
        return [
            SELECT Id, DExId__c, Work_Descriptions__c
            FROM Work_Description__c
            WHERE Working_Category_TRN__c = :workCatId
              AND DExId__c LIKE :('%' + searchKey + '%')
            ORDER BY CreatedDate DESC
        ];
    }

    @AuraEnabled(cacheable=true)
    public static List<Work_Package__c> getWorkPackages(Id workDescId, String searchKey) {
        return [
            SELECT Id, Work_Package__c, PExId__c, Master_Code__c,Index__c
            FROM Work_Package__c
            WHERE Work_Description__c = :workDescId
              AND PExId__c LIKE :('%' + searchKey + '%')
            ORDER BY CreatedDate DESC
        ];
    }

    @AuraEnabled(cacheable=true)
    public static List<Work_Item__c> getWorkItems(Id workPkgId, String searchKey) {
        return [
            SELECT Id, Product__r.Name, Sale_Rate__c
            FROM Work_Item__c
            WHERE Work_Package__c = :workPkgId
              AND Product__r.Name LIKE :('%' + searchKey + '%')
            ORDER BY CreatedDate DESC
        ];
    }

    @AuraEnabled
    public static void copyData(Id workPackageId) {
        Work_Package__c original = [
            SELECT Name FROM Work_Package__c WHERE Id = :workPackageId LIMIT 1
        ];
        Work_Package__c clone = original.clone(false, true, false, false);
        insert clone;

        List<Work_Item__c> items = [
            SELECT Name FROM Work_Item__c WHERE Work_Package__c = :workPackageId
        ];
        List<Work_Item__c> clones = new List<Work_Item__c>();
        for (Work_Item__c item : items) {
            Work_Item__c clonedItem = item.clone(false, true, false, false);
            clonedItem.Work_Package__c = clone.Id;
            clones.add(clonedItem);
        }
       // insert clones;
    }
}