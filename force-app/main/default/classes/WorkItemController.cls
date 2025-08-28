public with sharing class WorkItemController {
    @AuraEnabled
    public static void saveWorkItems(List<Work_Item__c> finalSelectedProducts) {
        if (finalSelectedProducts != null && !finalSelectedProducts.isEmpty()) {
            insert finalSelectedProducts;
        }
    }
}