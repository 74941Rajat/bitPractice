trigger WhileUpdateMasterCodeInPackage on Work_Package__c (after update) {
    Set<Id> sourceRateAnalysisIds = new Set<Id>();
    List<Decimal> masterCodes = new List<Decimal>();
    Set<Id> targetRateAnalysisIds = new Set<Id>();
    Set<Id> updatedWorkPackageIds = new Set<Id>();

    // Step 1: Extract and validate master codes
    for (Work_Package__c wp : Trigger.new) {
        Work_Package__c oldWp = Trigger.oldMap.get(wp.Id);

        if (wp.Master_Code__c != null && wp.Master_Code__c != oldWp.Master_Code__c) {
            if (!Pattern.matches('^[a-zA-Z0-9]+-\\d+(\\.\\d+)?$', wp.Master_Code__c)) {
                wp.addError('Master Code format is invalid. Expected format: <RateAnalysisId>-<Number>');
                continue;
            }

            List<String> parts = wp.Master_Code__c.split('-');
            sourceRateAnalysisIds.add(parts[0]);

            try {
                masterCodes.add(Decimal.valueOf(parts[1]));
            } catch (Exception e) {
                wp.addError('Invalid number format in Master_Code__c.');
                continue;
            }

            targetRateAnalysisIds.add(wp.Rate_Analysis__c);
            updatedWorkPackageIds.add(wp.Id);
        }
    }

    if (updatedWorkPackageIds.isEmpty()) return;

    // Step 2: Get valid Rate Analysis IDs
    Set<Id> validRateAnalysisIds = new Set<Id>();
    for (Rate_Analysis__c ra : [
        SELECT Id FROM Rate_Analysis__c WHERE Id IN :sourceRateAnalysisIds
    ]) {
        validRateAnalysisIds.add(ra.Id);
    }

    // Step 3: Get Work Items from master packages
    List<Work_Item__c> sourceWorkItems = [
        SELECT Product__c, Quantity__c, Work_Package__r.Index__c, Rate_Analysis__c
        FROM Work_Item__c
        WHERE Rate_Analysis__c IN :validRateAnalysisIds
    ];

    Map<Id, Decimal> productToQtyMap = new Map<Id, Decimal>();
    Set<Id> productIds = new Set<Id>();

    for (Work_Item__c wi : sourceWorkItems) {
        if (wi.Work_Package__r != null && masterCodes.contains(wi.Work_Package__r.Index__c)) {
            if (wi.Product__c != null) {
                productIds.add(wi.Product__c);
                productToQtyMap.put(wi.Product__c, wi.Quantity__c);
            }
        }
    }

    // Step 4: Get target Rate Analysis to Price Book mapping
    Map<Id, Id> rateToPricebookMap = new Map<Id, Id>();
    Set<Id> priceBookIds = new Set<Id>();
    for (Rate_Analysis__c ra : [
        SELECT Id, Price_Book__c FROM Rate_Analysis__c WHERE Id IN :targetRateAnalysisIds
    ]) {
        if (ra.Price_Book__c != null) {
            rateToPricebookMap.put(ra.Id, ra.Price_Book__c);
            priceBookIds.add(ra.Price_Book__c);
        }
    }

    // Step 5: Get PricebookEntry info
    Map<Id, Decimal> productPriceMap = new Map<Id, Decimal>();
    for (PricebookEntry pbe : [
        SELECT Product2Id, UnitPrice, Discounted_List_Price__c
        FROM PricebookEntry
        WHERE Pricebook2Id IN :priceBookIds AND Product2Id IN :productIds
    ]) {
        productPriceMap.put(pbe.Product2Id, pbe.Discounted_List_Price__c);
    }

    // Step 6: Check existing work items on target packages
    Map<Id, Integer> packageToItemCount = new Map<Id, Integer>();
    AggregateResult[] targetItemCounts = [
        SELECT Work_Package__c pkg, COUNT(Id) total
        FROM Work_Item__c
        WHERE Rate_Analysis__c IN :targetRateAnalysisIds
        AND Work_Package__c IN :updatedWorkPackageIds
        GROUP BY Work_Package__c
    ];

    for (AggregateResult ar : targetItemCounts) {
        packageToItemCount.put((Id) ar.get('pkg'), (Integer) ar.get('total'));
    }

    // Step 7: Get Work_Package__c Ids from masterCodes (Index__c)
    Map<Decimal, Id> masterIndexToPackageId = new Map<Decimal, Id>();
    for (Work_Package__c wp : [
        SELECT Id, Index__c FROM Work_Package__c
        WHERE Rate_Analysis__c IN :sourceRateAnalysisIds AND Index__c IN :masterCodes
    ]) {
        masterIndexToPackageId.put(wp.Index__c, wp.Id);
    }

    // Step 8: Get item counts for master packages (by Id)
    Map<Id, Integer> masterPackageToItemCount = new Map<Id, Integer>();
    AggregateResult[] masterItemCounts = [
        SELECT Work_Package__c pkg, COUNT(Id) total
        FROM Work_Item__c
        WHERE Work_Package__c IN :masterIndexToPackageId.values()
        GROUP BY Work_Package__c
    ];

    for (AggregateResult ar : masterItemCounts) {
        masterPackageToItemCount.put((Id) ar.get('pkg'), (Integer) ar.get('total'));
    }

    // Step 9: Create new Work Items (even if price missing)
    List<Work_Item__c> workItemsToInsert = new List<Work_Item__c>();

    for (Work_Package__c wp : Trigger.new) {
        Work_Package__c oldWp = Trigger.oldMap.get(wp.Id);

        if (wp.Master_Code__c != null && wp.Master_Code__c != oldWp.Master_Code__c) {
            List<String> parts = wp.Master_Code__c.split('-');
            Id sourceRAId = parts[0];
            Decimal masterIndex;
            try {
                masterIndex = Decimal.valueOf(parts[1]);
            } catch (Exception e) {
                continue;
            }

            if (!validRateAnalysisIds.contains(sourceRAId)) {
                wp.addError('Rate Analysis ID from Master Code is invalid or does not exist.');
                continue;
            }

            if (packageToItemCount.containsKey(wp.Id) && packageToItemCount.get(wp.Id) > 0) {
                wp.addError('Work items already exist on this Work Package.');
                continue;
            }

            Id masterPackageId = masterIndexToPackageId.get(masterIndex);
            if (masterPackageId == null || !masterPackageToItemCount.containsKey(masterPackageId) || masterPackageToItemCount.get(masterPackageId) == 0) {
                wp.addError('The Master Code does not have any associated Work Items.');
                continue;
            }

            for (Id productId : productToQtyMap.keySet()) {
                Work_Item__c wi = new Work_Item__c();
                wi.Product__c = productId;
                wi.Rate__c = productPriceMap.containsKey(productId) ? productPriceMap.get(productId) : 0;
                wi.Sale_Rate__c = productPriceMap.containsKey(productId) ? productPriceMap.get(productId) : 0;
                wi.Rate_Analysis__c = wp.Rate_Analysis__c;
                wi.Work_Package__c = wp.Id;
                wi.Related_Work_Package__c = wp.Work_Package__c;
                wi.Related_Work_Description__c = wp.Related_Work_Descriptions__c;
                wi.Quantity__c = productToQtyMap.get(productId);
                workItemsToInsert.add(wi);
            }
        }
    }

    // Step 10: Insert Work Items
    insert workItemsToInsert;
}