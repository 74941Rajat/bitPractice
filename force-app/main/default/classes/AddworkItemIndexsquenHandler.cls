public class AddworkItemIndexsquenHandler {
     public static void handleIndex(List<Work_Item__c> packlist,set<Id>RateId){
         Set<Id> decsId = new Set<Id>();
        for (Work_Item__c wd : packlist) {
          decsId.add(wd.Work_Package__c);
        }
         AggregateResult[] res2 = [
            SELECT MAX(Index__c) maxIdx 
            FROM Work_Item__c 
            WHERE Rate_Analysis__c IN :RateId 
            AND Work_Package__c IN :decsId
        ];
       Decimal maxpacIndex = (res2.isEmpty() || res2[0].get('maxIdx') == null) ? 0 : (Decimal)res2[0].get('maxIdx');
        system.debug(maxpacIndex);
        decimal descIndex=0;
         string dsecrat='';
        list<Work_Package__c> decIndex=[Select Id,Index__c,Related_Work_Descriptions__c from Work_Package__c Where Id=:decsId];
        for(Work_Package__c wd:decIndex){
            descIndex=wd.Index__c;
            dsecrat=wd.Related_Work_Descriptions__c;
        }
        system.debug(descIndex);
         
         list<Rate_Analysis__c>ratelist=[SELECT Id, Price_Book__c, Name FROM Rate_Analysis__c WHERE Id IN:RateId];
         set<Id>priceBookId=new Set<Id>();
         for(Rate_Analysis__c rate:ratelist){
             priceBookId.add(rate.Price_Book__c);
         }
         list<PricebookEntry>productentrys=[SELECT Id, Pricebook2Id, Product2Id, Name,Discounted_List_Price__c, 
                                            UnitPrice, IsActive FROM PricebookEntry WHERE Pricebook2Id IN:priceBookId AND IsActive=true];
         map<Id,decimal> productsdata=new map<Id,decimal>();
         for(PricebookEntry pr:productentrys){
             if(priceBookId.contains(pr.Pricebook2Id)){
                 productsdata.put(pr.Product2Id,pr.Discounted_List_Price__c);
             }
         }
        decimal Addindex=0.000001;
      for (Work_Item__c wp : packlist) {
    if (productsdata.containsKey(wp.Product__c)) {
        if (maxpacIndex != 0.000000) {
            wp.Index__c = maxpacIndex + Addindex;
        } else {
            wp.Index__c = descIndex + Addindex;
        }
        wp.Related_Work_Description__c = dsecrat;
        wp.Rate__c = productsdata.get(wp.Product__c);
        wp.Sale_Rate__c = productsdata.get(wp.Product__c);
    }
    Addindex += 0.000001;
}

    }
    
    
 // ------------------------------work item while update----------------------------------------------------    
    
    
   public static void handleupdateIndex(List<Work_Item__c> packlist, Set<Id> RateId) {

    // Collect Work Package Ids
    Set<Id> packageIds = new Set<Id>();
    for (Work_Item__c item : packlist) {
        if (item.Work_Package__c != null) {
            packageIds.add(item.Work_Package__c);
        }
    }

    // Fetch Work Package details
    String relatedWorkDescription = '';
    if (!packageIds.isEmpty()) {
        List<Work_Package__c> packages = [
            SELECT Id, Index__c, Related_Work_Descriptions__c 
            FROM Work_Package__c 
            WHERE Id IN :packageIds
        ];
        // Assuming all Work Items belong to the same Work Package, so taking the first one's Related_Work_Descriptions__c
        if (!packages.isEmpty()) {
            relatedWorkDescription = packages[0].Related_Work_Descriptions__c;
        }
    }

    // Fetch Pricebook Ids
    Set<Id> priceBookIds = new Set<Id>();
    if (!RateId.isEmpty()) {
        for (Rate_Analysis__c rate : [
            SELECT Id, Price_Book__c 
            FROM Rate_Analysis__c 
            WHERE Id IN :RateId
        ]) {
            if (rate.Price_Book__c != null) {
                priceBookIds.add(rate.Price_Book__c);
            }
        }
    }

    // Map Product Id to Unit Price
    Map<Id, Decimal> productPriceMap = new Map<Id, Decimal>();
    if (!priceBookIds.isEmpty()) {
        for (PricebookEntry entry : [
            SELECT Product2Id, UnitPrice,Discounted_List_Price__c 
            FROM PricebookEntry 
            WHERE Pricebook2Id IN :priceBookIds AND IsActive = true
        ]) {
            productPriceMap.put(entry.Product2Id, entry.Discounted_List_Price__c);
        }
    }

    // Update Work Items only if Product is changed
    for (Work_Item__c item : packlist) {
        Work_Item__c oldItem = (Work_Item__c) Trigger.oldMap.get(item.Id);    
        if (item.Product__c != oldItem.Product__c && productPriceMap.containsKey(item.Product__c)) {
            item.Related_Work_Description__c = relatedWorkDescription;
            item.Rate__c = productPriceMap.get(item.Product__c);
            item.Sale_Rate__c = productPriceMap.get(item.Product__c);
        }
    }
}

}