public with sharing class PricebookEntryController {
    @AuraEnabled(cacheable=true)
    public static List<PricebookEntry> getFilteredEntries(Id pricebookId, String searchKey) {
        String key = '%' + searchKey + '%';
        return [
            SELECT Id, Product2.Name, Product2Id, UnitPrice, Discount__c, UseStandardPrice, ProductCode,Discounted_List_Price__c
            FROM PricebookEntry
            WHERE Pricebook2Id = :pricebookId
            AND Product2.Name LIKE :key
            ORDER BY Product2.Name
        ];
    }

    @AuraEnabled
    public static void updateEntries(List<PricebookEntry> entriesToUpdate) {
        update entriesToUpdate;
    }
}