public class RateAnalysisHierarchyCopier {
    public static void copyHierarchy(Id sourceRateAnalysisId, Id targetRateAnalysisId) {
        bypassTrigger.passtrigger1(new set<Id>{targetRateAnalysisId});
        // Step 1: Clone Categories
        List<Working_Category_TRN__c> oldCats = [
            SELECT Id, Work_Category__c, Rate_Analysis__c, sum_of_description_Amt__c, Index__c, OH_Percentage__c, Profit_Percentage__c, 
            Related_Record_Id__c, ExId__c, Amt_with_OHP__c, Section__c, Category_on_Tender__c FROM Working_Category_TRN__c
            WHERE Rate_Analysis__c = :sourceRateAnalysisId
        ];

        Map<Id, Id> oldCatToNewCat = new Map<Id, Id>();
        List<Working_Category_TRN__c> newCats = new List<Working_Category_TRN__c>();
        for (Working_Category_TRN__c oldCat : oldCats) {
            Working_Category_TRN__c newCat = oldCat.clone(false, true, false, false);
            newCat.Rate_Analysis__c = targetRateAnalysisId;
            newCats.add(newCat);
        }
        insert newCats;
        for (Integer i = 0; i < oldCats.size(); i++) {
            oldCatToNewCat.put(oldCats[i].Id, newCats[i].Id);
        }
         bypassTrigger.passtrigger(new set<Id>{targetRateAnalysisId});
        // Step 2: Clone Descriptions
        List<Work_Description__c> oldDescs = [
            SELECT Id,DExId__c, Related_Work_Category__c, Work_Descriptions__c, Quantity__c, Working_Category_TRN__c, Rate_Analysis__c, 
            Sum_of_Packages_Amt__c, UMO__c, Amount_of_Description_Without_OHP__c, Index__c FROM Work_Description__c
            WHERE Working_Category_TRN__c IN :oldCatToNewCat.keySet()
        ];

        Map<Id, Id> oldDescToNewDesc = new Map<Id, Id>();
        List<Work_Description__c> newDescs = new List<Work_Description__c>();
        for (Work_Description__c oldDesc : oldDescs) {
            Work_Description__c newDesc = oldDesc.clone(false, true, false, false);
            newDesc.Working_Category_TRN__c = oldCatToNewCat.get(oldDesc.Working_Category_TRN__c);
            newDesc.Rate_Analysis__c = targetRateAnalysisId;
            newDescs.add(newDesc);
        }
        insert newDescs;
        for (Integer i = 0; i < oldDescs.size(); i++) {
            oldDescToNewDesc.put(oldDescs[i].Id, newDescs[i].Id);
        }
          bypassTrigger.passtrigger(new set<Id>{targetRateAnalysisId});
        // Step 3: Clone Packages
        List<Work_Package__c> oldPkgs = [
          SELECT Id, Work_Package__c, Work_Description__c, Rate_Analysis__c, Amount__c,
            Work_Category__c, Related_Work_Description__c, PExId__c, Quantity__c, Related_Work_Descriptions__c, 
            Master_Code__c, Amount_without_OHP__c, UMO__c, Amt_with_OHP__c, Section__c, Index__c FROM Work_Package__c
            WHERE Work_Description__c IN :oldDescToNewDesc.keySet()
        ];

        Map<Id, Id> oldPkgToNewPkg = new Map<Id, Id>();
        List<Work_Package__c> newPkgs = new List<Work_Package__c>();
        for (Work_Package__c oldPkg : oldPkgs) {
            Work_Package__c newPkg = oldPkg.clone(false, true, false, false);
            newPkg.Work_Description__c = oldDescToNewDesc.get(oldPkg.Work_Description__c);
            newPkg.Rate_Analysis__c = targetRateAnalysisId;
            newPkgs.add(newPkg);
        }
        insert newPkgs;
        for (Integer i = 0; i < oldPkgs.size(); i++) {
            oldPkgToNewPkg.put(oldPkgs[i].Id, newPkgs[i].Id);
        }
       bypassTrigger.passtrigger(new set<Id>{targetRateAnalysisId});
        // Step 4: Clone Items
        List<Work_Item__c> oldItems = [
            SELECT Id, Related_Work_Description__c, Related_Work_Package__c, Product__c, Rate_Analysis__c, 
            Work_Package__c, Work_Description__c, Price_Book__c, Quantity__c, Rate__c, Sale_Rate__c, Amount__c, 
            Product_Category__c, Related_Work_Category__c, Related_cat__c, type__c, 
            Saection__c, UOM__c, OH_Percent__c,  Amount_of_Item_With_OHP__c, Index__c FROM Work_Item__c
            WHERE Work_Package__c IN :oldPkgToNewPkg.keySet()
        ];

        List<Work_Item__c> newItems = new List<Work_Item__c>();
        for (Work_Item__c oldItem : oldItems) {
            Work_Item__c newItem = oldItem.clone(false, true, false, false);
            newItem.Work_Package__c = oldPkgToNewPkg.get(oldItem.Work_Package__c);
            newItem.Rate_Analysis__c = targetRateAnalysisId;
            newItems.add(newItem);
        }
        insert newItems;

        System.debug('✅ Rate Analysis Hierarchy Cloned Successfully');
       // step 5: upadate workItems Rate 
       
        list<Rate_Analysis__c>ratelist=[SELECT Id, Price_Book__c, Name FROM Rate_Analysis__c where Id =:targetRateAnalysisId];
        set<Id>Product2Ids=new set<Id>();
        
        for(Rate_Analysis__c rateany:ratelist){
            if(rateany.Price_Book__c !=null){
                Product2Ids.add(rateany.Price_Book__c );
            }
        }
        list<PricebookEntry>prislist=[SELECT Id, UnitPrice, Product2Id, Product2.Name,Discounted_List_Price__c
            FROM PricebookEntry 
            WHERE Pricebook2Id =:Product2Ids];
        
        //Upadate rate according to price book
        Map<Id,Decimal>productlist=new Map<Id,Decimal>();
        for(PricebookEntry prlist:prislist){
             productlist.put(prlist.Product2Id,prlist.Discounted_List_Price__c);
        }
         List<Work_Item__c> newItems1 = [
            SELECT Id, Related_Work_Description__c, Related_Work_Package__c, Product__c, Rate_Analysis__c, 
            Work_Package__c, Work_Description__c, Price_Book__c, Quantity__c, Rate__c, Sale_Rate__c, Amount__c, 
            Product_Category__c, Related_Work_Category__c, Related_cat__c, type__c, 
            Saection__c, UOM__c, OH_Percent__c, Amount_of_Item_With_OHP__c, Index__c FROM Work_Item__c
            WHERE Rate_Analysis__c=:targetRateAnalysisId
        ];
        list<Work_Item__c>updaterate=new list<Work_Item__c>();
        for(Work_Item__c wr:newItems1){
            
            if(productlist.containskey(wr.Product__c)){
                wr.Rate__c=productlist.get(wr.Product__c);
                wr.Sale_Rate__c=productlist.get(wr.Product__c);
                updaterate.add(wr);
            }
        }
        update updaterate;
    }
}