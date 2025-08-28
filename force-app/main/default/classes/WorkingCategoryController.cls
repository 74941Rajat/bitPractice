public with sharing class WorkingCategoryController {
    
    @AuraEnabled(cacheable=true)
    public static List<Working_Category_TRN__c> getWorkingCategories(Id trnId) {
        return [
            SELECT Id,
                   Name,
                   Work_Category__r.Name,
                   sum_of_description_Amt__c, 
                   OH_Percentage__c,
                   Profit_Percentage__c,
                   Amt_with_OHP__c
            FROM Working_Category_TRN__c
            WHERE Rate_Analysis__c = :trnId
        ];
    }

    @AuraEnabled
    public static void deleteCategory(Id recordId) {
        Working_Category_TRN__c recordToDelete = [SELECT Id FROM Working_Category_TRN__c WHERE Id = :recordId LIMIT 1];
        delete recordToDelete;
    }

    @AuraEnabled
    public static void updateCategories(List<Working_Category_TRN__c> updatedList) {
        if (updatedList != null && !updatedList.isEmpty()) {
            update updatedList;
        }
    }
}