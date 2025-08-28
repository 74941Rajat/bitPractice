public class createBlankpackfordecscontsQunfun {
    public static void createnull(Id importBatchId){
        
        list<Work_Description__c>worklist=[SELECT Id, DExId__c, Related_Work_Category__c, Work_Descriptions__c, Quantity__c, Name,
                                           Working_Category_TRN__c,Sum_of_Packages_Amt__c, 
                                           Rate_Analysis__c, UMO__c, Amount_of_Description_Without_OHP__c, Index__c FROM Work_Description__c
                                           WHERE Rate_Analysis__c =:importBatchId ];
        Set<Id> newWorkDescIds = new Set<Id>();

    for (Work_Description__c wd :worklist) {
        newWorkDescIds.add(wd.Id);
    }

    // Query existing Work_Package__c records related to new Work_Description__c records
    Map<Id, Work_Package__c> existingPackages = new Map<Id, Work_Package__c>();
    for (Work_Package__c wp : [
        SELECT Id, Work_Description__c 
        FROM Work_Package__c 
        WHERE Work_Description__c IN :newWorkDescIds
    ]) {
        existingPackages.put(wp.Work_Description__c, wp);
    }

    List<Work_Package__c> packagesToInsert = new List<Work_Package__c>();

    for (Work_Description__c wd : worklist) {
        if (!existingPackages.containsKey(wd.Id)&&wd.Quantity__c!=null) {
            packagesToInsert.add(new Work_Package__c(
                Work_Package__c='null',
                PExId__c=wd.DExId__c+'.null',
                Rate_Analysis__c=wd.Rate_Analysis__c,
                Index__c=wd.Index__c+0.0001,
                Work_Description__c = wd.Id,
                Related_Work_Descriptions__c=wd.Work_Descriptions__c
            ));
        }
    }

    if (!packagesToInsert.isEmpty()) {
        insert packagesToInsert;
    }
    }
    
  //--------------------------------------------------------------------------------------------------------------------------  
    public static void createNullUpadate(Id rateAnalysisId) {
        
        // Step 1: Query Work_Description__c records for the given Rate Analysis
        List<Work_Description__c> workList = [
            SELECT Id, DExId__c, Related_Work_Category__c, Work_Descriptions__c, Quantity__c, Name,
                   Working_Category_TRN__c, Sum_of_Packages_Amt__c, 
                   Rate_Analysis__c, UMO__c, Amount_of_Description_Without_OHP__c, Index__c
            FROM Work_Description__c
            WHERE Rate_Analysis__c = :rateAnalysisId
        ];
        
        // Step 2: Collect Work_Description__c Ids where Quantity__c is not null
        Set<Id> workDescIdsWithQuantity = new Set<Id>();
        for (Work_Description__c wd : workList) {
            if (wd.Quantity__c != null) {
                workDescIdsWithQuantity.add(wd.Id);
            }
        }
        
        if (workDescIdsWithQuantity.isEmpty()) {
            return; // No eligible Work Descriptions, exit early
        }
        
        // Step 3: Query existing Work_Package__c records for these Work_Description__c Ids
        Set<Id> workDescIdsWithPackage = new Set<Id>();
        for (Work_Package__c wp : [
            SELECT Id, Work_Description__c 
            FROM Work_Package__c 
            WHERE Work_Description__c IN :workDescIdsWithQuantity
        ]) {
            workDescIdsWithPackage.add(wp.Work_Description__c);
        }
        
        // Step 4: Prepare Work_Package__c records to insert for eligible Work_Description__c
        List<Work_Package__c> packagesToInsert = new List<Work_Package__c>();
        
        for (Work_Description__c wd : workList) {
            if (wd.Quantity__c != null && !workDescIdsWithPackage.contains(wd.Id)) {
                packagesToInsert.add(new Work_Package__c(
                    Work_Package__c = 'null', // Assuming this is some custom field? Double-check the API name
                    PExId__c = wd.DExId__c + '.null',
                    Rate_Analysis__c = wd.Rate_Analysis__c,
                    Index__c = wd.Index__c+0.0001,
                    Work_Description__c = wd.Id,
                    Related_Work_Descriptions__c = wd.Work_Descriptions__c
                ));
            }
          
        }
        
        // Step 5: Insert new Work_Package__c records if needed
        if (!packagesToInsert.isEmpty()) {
            insert packagesToInsert;
        }
    }



}