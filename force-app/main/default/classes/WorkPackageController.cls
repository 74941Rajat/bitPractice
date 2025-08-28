public with sharing class WorkPackageController {
    @AuraEnabled(cacheable=true)
    public static List<Work_Package__c> fetchPackages(String recordId) {
        return [
            SELECT Id, Name, Rate_Analysis__c, Work_Description__c, Work_Package__c,
                   Work_Description__r.Name, Work_Description__r.Work_Descriptions__c, Index__c, PExId__c,Work_Category__c,Related_Work_Descriptions__c
            FROM Work_Package__c 
            WHERE Rate_Analysis__c = :recordId
        ];
    }

    @AuraEnabled(cacheable=true)
    public static List<PricebookEntry> getPricebooksIds(String recordId, String ProductName) {
        Rate_Analysis__c rateAnalysis = [
            SELECT Price_Book__c 
            FROM Rate_Analysis__c 
            WHERE Id = :recordId 
            LIMIT 1
        ];

        if (rateAnalysis.Price_Book__c != null) {
            String filter = '%' + (String.isBlank(ProductName) ? '' : ProductName) + '%';
            return [
                SELECT Id, UnitPrice, Product2Id, Product2.Name, Pricebook2Id, Pricebook2.Name
                FROM PricebookEntry 
                WHERE Pricebook2Id = :rateAnalysis.Price_Book__c 
                AND Product2.Name LIKE :filter
            ];
        }

        return new List<PricebookEntry>();
    }
}