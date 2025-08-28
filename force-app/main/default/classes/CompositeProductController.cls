public with sharing class CompositeProductController {
    @AuraEnabled(cacheable=true)
    public static List<Composite_Product__c> getCompositeProducts(Id productId) {
        return [
            SELECT Id, Product_Name__c, Quantity__c, Base_Rate__c, Sale_Rate__c, TotalAmount__c
            FROM Composite_Product__c
            WHERE Main_Product__c = :productId
        ];
    }

    @AuraEnabled
    public static void deleteCompositeProduct(Id recordId) {
        delete [SELECT Id FROM Composite_Product__c WHERE Id = :recordId];
    }

    @AuraEnabled
    public static void updateCompositeProducts(List<Composite_Product__c> updatedList) {
        update updatedList;
    }


    @AuraEnabled
    public static void saveCompositeProducts(List<Composite_Product__c> compositeList) {
        if (compositeList != null && !compositeList.isEmpty()) {
            insert compositeList;
        }
    }

}