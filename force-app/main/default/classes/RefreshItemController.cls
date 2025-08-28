public without sharing class RefreshItemController {
   @AuraEnabled
   public static void RefreshRate(Id recordId){

     Database.executeBatch(new RefreshWorkItemRates(recordId), 200);
   }
}