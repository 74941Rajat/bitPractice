public with sharing class PricebookController {
    @AuraEnabled(cacheable=true)
    public static List<Pricebook2> getActivePricebooks() {
        return [SELECT Id, Name FROM Pricebook2 WHERE IsActive = true ORDER BY Name];

    }

    @AuraEnabled(cacheable=true)
    public static List<PricebookEntry> getProductsByPricebook() {
        
        // Fetch Standard Price Book
        Pricebook2 standardPb = [
            SELECT Id 
            FROM Pricebook2 
            WHERE IsStandard = true 
            LIMIT 1
        ];

        // Fetch Active Products from Standard Price Book
        return [
            SELECT Id, UnitPrice, Product2Id, Product2.Name 
            FROM PricebookEntry 
            WHERE Pricebook2Id = :standardPb.Id AND IsActive = true
        ];
    }

    @AuraEnabled
    public static void giveTheRateofUpdatepriceBook(Id pricebookId, Id productId) {
       Map<string,decimal>priceproductId=new Map<string,decimal>();
        list<PricebookEntry>prEntry=[  SELECT Id, UnitPrice, Product2Id, Product2.Name 
        FROM PricebookEntry 
        WHERE Pricebook2Id =:pricebookId AND IsActive = true];
         
        for(PricebookEntry pr:prEntry){
            priceproductId.put(pr.Product2Id,pr.UnitPrice);
        }

        list<Composite_Product__c>comProduct=[SELECT Id, Main_Product__c, Base_Rate__c,
         Sale_Rate__c, Quantity__c, Product_Name__c, TotalAmount__c, 
         product_Id__c FROM Composite_Product__c WHERE Main_Product__c IN:priceproductId.keyset()];

     list<Composite_Product__c>updaterate=new list<Composite_Product__c>();
         for(Composite_Product__c com:comProduct){
              if(priceproductId.containskey(com.product_Id__c)){
                      decimal unitprice=priceproductId.get(com.product_Id__c);
                      com.Base_Rate__c=unitprice;
                      updaterate.add(com);
              }
         }

             update updaterate;
}
}