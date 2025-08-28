public with sharing class ReferWorkItemController {
    @AuraEnabled(cacheable=true)
    public static List<Work_Item__c> workitemList(String rateAnalysisId, String masterCode) {
  return[
            SELECT Id, Related_Work_Description__c, Related_Work_Package__c,  Product__c, Product__r.Name, Rate_Analysis__c, 
                   Work_Package__c, Work_Description__c, Quantity__c, Price_Book__c, Rate__c, Sale_Rate__c, Amount__c, 
                   Product_Category__c, Related_Work_Category__c, Related_cat__c, type__c, Saection__c, UOM__c, OH_Percent__c,
                    Amount_of_Item_With_OHP__c, Index__c
            FROM Work_Item__c
            WHERE Rate_Analysis__c =:rateAnalysisId
              AND Work_Package__r.Master_Code__c =:masterCode
        ];
    }
}