public class RefreshWorkItemRates implements Database.Batchable<SObject>{
    private Id RateAnylisisId;
    public RefreshWorkItemRates(Id rateId)
    {
        this.RateAnylisisId=rateId;
    }
    
    public Database.QueryLocator start(Database.BatchableContext BC)
    {
        return Database.getQueryLocator([SELECT Id, Name, Quantity__c, Rate__c, Sale_Rate__c, Rate_Analysis__c,Work_Package__c,Related_Work_Description__c,
                                         Related_Work_Package__c,Product__c FROM Work_Item__c where Rate_Analysis__c =:RateAnylisisId]);
    }
    
    public void Execute(Database.BatchableContext BC, list<Work_Item__c>Scope){
         if (scope == null || scope.isEmpty()) return;
         bypassTrigger.passtrigger(new Set<Id>{RateAnylisisId});
        //step1: Find the price book of related rateanylisis
        list<Rate_Analysis__c>RateaanylisisList=[SELECT Id, Price_Book__c, Stages__c 
                                                 FROM Rate_Analysis__c where Id =:RateAnylisisId];
        set<Id>PriceBookId=new set<Id>();
        for(Rate_Analysis__c Ra:RateaanylisisList)
        {
            PriceBookId.add(ra.Price_Book__c);
        }
       // system.debug('priceBookId'+PriceBookId);
       set<Id>workpackId=new set<Id>();
        for(Work_Item__c wi:Scope){
            workpackId.add(wi.Work_Package__c);
        }
       list<Work_Package__c>workpacklist=[SELECT Work_Package__c, Related_Work_Descriptions__c,Id
                                          FROM Work_Package__c where Id IN:workpackId];
        Map<Id,String>workpackText=new Map<Id,String>();
        Map<Id,String>workdecText=new Map<Id,String>();
        for(Work_Package__c wp:workpacklist){
            workpackText.put(wp.Id,wp.Work_Package__c);
            workdecText.put(wp.Id,wp.Related_Work_Descriptions__c);
        }
     
        // step2: Fetch all the Product into the price Book 
        list<PricebookEntry>updateProductList=[SELECT Id, Pricebook2Id, Product2Id, UnitPrice,
                                Discounted_List_Price__c, Discount__c, Name
                                               FROM PricebookEntry where Pricebook2Id=:PriceBookId];
        Map<Id,Decimal>productMap=new Map<Id,Decimal>();
        for(PricebookEntry pr:updateProductList){
            productMap.put(pr.Product2Id,pr.Discounted_List_Price__c);
        }
        //system.debug('productRate= '+productMap);
        
        // step3: Check product is Mesllinous or not , and assign the updated value to product.  
        list<Variable__c>miscullenuousItem=[Select Id, Name, Parameter__c,
                                            Object_Type__c from Variable__c where Name='ExpectedProduct'];  
        set<String>allVariable=new set<string>();
        for(Variable__c var:miscullenuousItem){
            if(productMap.containsKey(var.Parameter__c)){
                allVariable.add(var.Parameter__c);
            }
            
            
        }
        system.debug(allVariable);
            
        list<Work_Item__c>updateWorkItem=new list<Work_Item__c>();
        for(Work_Item__c wi:Scope)
        {
            if(productMap.containsKey(wi.Product__c)&&allVariable.contains(wi.Product__c))
            {
                 wi.Rate__c=productMap.get(wi.Product__c);
                updateWorkItem.add(wi);
            }
            else if(productMap.containsKey(wi.Product__c))
            {
                wi.Rate__c=productMap.get(wi.Product__c);
                wi.Sale_Rate__c=productMap.get(wi.Product__c);
                updateWorkItem.add(wi);
            }
            if(workpackText.containsKey(wi.Work_Package__c)){
                wi.Related_Work_Description__c=workdecText.get(wi.Work_Package__c);
                wi.Related_Work_Package__c=workpackText.get(wi.Work_Package__c);
            }
            
             //system.debug('Workitem= '+wi); 
        }
        if(!updateWorkItem.isEmpty()){
            update updateWorkItem;
        }
        
        
    }
    public void finish(Database.BatchableContext BC){
            bypassTrigger.passtrigger(new Set<Id>{RateAnylisisId});
        list<Work_Item__c>wi=[SELECT Id, Index__c, Quantity__c, Product__c, Related_Work_Description__c, Related_Work_Package__c, Work_Package__c, Rate_Analysis__c FROM Work_Item__c where Rate_Analysis__c =:RateAnylisisId];
list<Work_Package__c>wp=[SELECT Work_Description__c, Related_Work_Descriptions__c, Rate_Analysis__c, Id FROM Work_Package__c where Rate_Analysis__c=:RateAnylisisId];
map<Id,string> despamp=new map<Id,String>();
for(Work_Package__c w:wp){
    despamp.put(w.Id,w.Related_Work_Descriptions__c);
}

        list<Work_Item__c>wii=new list<Work_Item__c>();
        for(Work_Item__c w:wi){
            w.Related_Work_Description__c=despamp.get(w.Work_Package__c);
            wii.add(w);
            system.debug(despamp.get(w.Work_Package__c));
        }
        update wii;
    }

    

}