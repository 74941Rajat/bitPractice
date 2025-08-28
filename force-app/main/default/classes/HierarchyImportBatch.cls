public class HierarchyImportBatch implements Database.Batchable<SObject>, Database.Stateful {

    private Id importBatchId;
    Map<String, Id> junctionExIdToIdMap = new Map<String, Id>();
    Map<String, Id> descriptionExIdToIdMap = new Map<String, Id>();
    Map<String, String> descriptionExIdToTextMap = new Map<String, String>();
    Map<Id, String> workingCategoryIdToSectionMap = new Map<Id, String>();

    public HierarchyImportBatch(Id recordId) {
        this.importBatchId = recordId;
    }

    public Database.QueryLocator start(Database.BatchableContext BC) {
        return Database.getQueryLocator([
            SELECT Name, Text__c, Rate_Analysis__c, Id__c, Sheet_Name__c, Index__c,
                   Master_Code__c, Unit_of_Measure__c, Quantity__c,Textual_Quantity__c
            FROM importDataHandler__c
            WHERE Rate_Analysis__c = :importBatchId
            ORDER BY Id__c
        ]);
    }

    public void execute(Database.BatchableContext BC, List<importDataHandler__c> scope) {
        if (scope == null || scope.isEmpty()) return;

        bypassTrigger.passtrigger(new Set<Id>{importBatchId});

        rebuildJunctionMap();
        processCategoryJunctions(scope);
        Boolean descriptionsInserted = processDescriptions(scope);

        if (descriptionsInserted) {
            rebuildDescriptionMaps();
        }

        processPackages(scope);
    }

    private void rebuildJunctionMap() {
        junctionExIdToIdMap.clear();
        for (Working_Category_TRN__c jn : [
            SELECT Id, ExId__c, Section__c
            FROM Working_Category_TRN__c
            WHERE Rate_Analysis__c = :importBatchId
        ]) {
            String key = (jn.Section__c != null ? jn.Section__c : 'UNKNOWN') + ':' + jn.ExId__c;
            junctionExIdToIdMap.put(key, jn.Id);
        }
    }

    private void rebuildDescriptionMaps() {
        descriptionExIdToIdMap.clear();
        descriptionExIdToTextMap.clear();

        for (Work_Description__c descs : [
            SELECT Id, DExId__c, Work_Descriptions__c, Working_Category_TRN__r.Section__c,Rate_Only__c
            FROM Work_Description__c
            WHERE Rate_Analysis__c = :importBatchId
        ]) {
            String section = descs.Working_Category_TRN__r.Section__c != null ? descs.Working_Category_TRN__r.Section__c : 'UNKNOWN';
            String key = section + ':' + descs.DExId__c;
            descriptionExIdToIdMap.put(key, descs.Id);
            descriptionExIdToTextMap.put(key, descs.Work_Descriptions__c);
        }
    }

    private void cacheWorkingCategorySections(Set<Id> workingCategoryIds) {
        if (workingCategoryIds == null || workingCategoryIds.isEmpty()) return;

        workingCategoryIdToSectionMap.clear();
        for (Working_Category_TRN__c wc : [
            SELECT Id, Section__c FROM Working_Category_TRN__c WHERE Id IN :workingCategoryIds
        ]) {
            workingCategoryIdToSectionMap.put(wc.Id, wc.Section__c);
        }
    }

    private void processCategoryJunctions(List<importDataHandler__c> scope) {
        List<Working_Category_TRN__c> toInsert = new List<Working_Category_TRN__c>();

        for (importDataHandler__c rec : scope) {
            String idVal = rec.Id__c != null ? rec.Id__c.trim() : null;
            if (String.isBlank(idVal)) continue;

            Integer level = idVal.split('\\.').size();
            if (level == 1) {
                String section = rec.Sheet_Name__c != null ? rec.Sheet_Name__c : 'UNKNOWN';
                String key = section + ':' + idVal;
                if (junctionExIdToIdMap.containsKey(key)) continue;

                toInsert.add(new Working_Category_TRN__c(
                    ExId__c = idVal,
                    Rate_Analysis__c = importBatchId,
                    Category_on_Tender__c = rec.Text__c,
                    Section__c = rec.Sheet_Name__c,
                    Index__c = rec.Index__c
                ));
            }
        }

        if (!toInsert.isEmpty()) {
            Database.SaveResult[] results = Database.insert(toInsert, false);
            for (Integer i = 0; i < results.size(); i++) {
                if (!results[i].isSuccess()) {
                    System.debug('❌ Category Insert Failed [' + i + ']: ' + results[i].getErrors()[0].getMessage());
                    System.debug('🧾 Record: ' + JSON.serialize(toInsert[i]));
                } else {
                    Working_Category_TRN__c inserted = toInsert[i];
                    String section = inserted.Section__c != null ? inserted.Section__c : 'UNKNOWN';
                    String key = section + ':' + inserted.ExId__c;
                    junctionExIdToIdMap.put(key, inserted.Id);
                }
            }
        }
    }

    private Boolean processDescriptions(List<importDataHandler__c> scope) {
        List<Work_Description__c> toInsert = new List<Work_Description__c>();
        Set<Id> workingCatIds = new Set<Id>();

        for (importDataHandler__c rec : scope) {
            String idVal = rec.Id__c != null ? rec.Id__c.trim() : null;
            if (String.isBlank(idVal)) continue;

            Integer level = idVal.split('\\.').size();
            if (level == 2) {
                String section = rec.Sheet_Name__c != null ? rec.Sheet_Name__c : 'UNKNOWN';
                String parentKey = section + ':' + idVal.split('\\.')[0];
                if (!junctionExIdToIdMap.containsKey(parentKey)) continue;

                String descKey = section + ':' + idVal;
                if (descriptionExIdToIdMap.containsKey(descKey)) continue;

                Id workingCatId = junctionExIdToIdMap.get(parentKey);

                Work_Description__c descn = new Work_Description__c(
                    DExId__c = idVal,
                    Work_Descriptions__c = rec.Text__c,
                    Rate_Analysis__c = rec.Rate_Analysis__c,
                    UMO__c = rec.Unit_of_Measure__c,
                    Quantity__c = rec.Quantity__c,
                    Index__c = rec.Index__c,
                    Working_Category_TRN__c = workingCatId
                );
                if(rec.Textual_Quantity__c!=null){
                    descn.Rate_Only__c=true;
                }
                toInsert.add(descn);
                workingCatIds.add(workingCatId);
            }
        }

        if (!toInsert.isEmpty()) {
            cacheWorkingCategorySections(workingCatIds);
            Database.SaveResult[] results = Database.insert(toInsert, false);
            for (Integer i = 0; i < results.size(); i++) {
                if (!results[i].isSuccess()) {
                    System.debug('❌ Description Insert Failed [' + i + ']: ' + results[i].getErrors()[0].getMessage());
                    System.debug('🧾 Record: ' + JSON.serialize(toInsert[i]));
                }
            }
            return true;
        }
        return false;
    }

    private void processPackages(List<importDataHandler__c> scope) {
        List<Work_Package__c> toInsert = new List<Work_Package__c>();

        for (importDataHandler__c rec : scope) {
            String idVal = rec.Id__c != null ? rec.Id__c.trim() : null;
            if (String.isBlank(idVal)) continue;

            Integer level = idVal.split('\\.').size();
            if (level == 3) {
                String section = rec.Sheet_Name__c != null ? rec.Sheet_Name__c : 'UNKNOWN';
                String descKey = section + ':' + idVal.substring(0, idVal.lastIndexOf('.'));
                Id relatedDescId = descriptionExIdToIdMap.get(descKey);
                String relatedDescText = descriptionExIdToTextMap.get(descKey);

                if (relatedDescId == null) {
                    System.debug('⚠️ Skipping Package: No related description for ' + descKey);
                    continue;
                }

                Work_Package__c pkg = new Work_Package__c(
                    PExId__c = idVal,
                    Work_Package__c = rec.Text__c,
                    Rate_Analysis__c = rec.Rate_Analysis__c,
                    Master_Code__c = rec.Master_Code__c,
                    UMO__c = rec.Unit_of_Measure__c,
                    Quantity__c = rec.Quantity__c,
                    Work_Description__c = relatedDescId,
                    Index__c = rec.Index__c,
                    Related_Work_Descriptions__c = relatedDescText
                );
                    if(rec.Textual_Quantity__c!=null){
                    pkg.Rate_Only__c=true;
                }
                toInsert.add(pkg);
            }
        }

        if (!toInsert.isEmpty()) {
            Database.SaveResult[] results = Database.insert(toInsert, false);
            for (Integer i = 0; i < results.size(); i++) {
                if (!results[i].isSuccess()) {
                    System.debug('❌ Package Insert Failed [' + i + ']: ' + results[i].getErrors()[0].getMessage());
                    System.debug('🧾 Record: ' + JSON.serialize(toInsert[i]));
                }
            }
        }
    }

    public void finish(Database.BatchableContext BC) {

    // Bypass trigger before making changes
    bypassTrigger.passtrigger(new Set<Id>{importBatchId});

    List<Work_Description__c> worklist = [
        SELECT Id, DExId__c, Related_Work_Category__c, Work_Descriptions__c, Quantity__c, Name,
               Working_Category_TRN__c, Sum_of_Packages_Amt__c, Rate_Analysis__c, UMO__c, 
               Amount_of_Description_Without_OHP__c, Index__c, Rate_Only__c
        FROM Work_Description__c
        WHERE Rate_Analysis__c = :importBatchId
    ];

    Set<Id> workDescIds = new Set<Id>();
    for (Work_Description__c wd : worklist) {
        workDescIds.add(wd.Id);
    }

    Map<Id, Work_Package__c> existingPackages = new Map<Id, Work_Package__c>();
    for (Work_Package__c wp : [
        SELECT Id, Work_Description__c
        FROM Work_Package__c
        WHERE Work_Description__c IN :workDescIds
    ]) {
        existingPackages.put(wp.Work_Description__c, wp);
    }

    List<Work_Package__c> packagesToInsert = new List<Work_Package__c>();

    for (Work_Description__c wd : worklist) {
        Boolean shouldInsert = (wd.Quantity__c != null) || (wd.Rate_Only__c == true);
        if (shouldInsert && !existingPackages.containsKey(wd.Id)) {
            Work_Package__c pkg = new Work_Package__c(
                Work_Package__c='null',
                PExId__c = wd.DExId__c + '.null',
                Rate_Analysis__c = wd.Rate_Analysis__c,
                Index__c = wd.Index__c+0.0001,
                Work_Description__c = wd.Id,
                Related_Work_Descriptions__c = wd.Work_Descriptions__c
                
            );
            packagesToInsert.add(pkg);
        }
    }

    if (!packagesToInsert.isEmpty()) {
        insert packagesToInsert;
    }

    if (importBatchId != null) {
        System.debug('✅ Hierarchy import complete for Rate Analysis ID: ' + importBatchId);
    } else {
        System.debug('⚠️ importBatchId is null, skipping post-processing.');
    }

    List<importDataHandler__c> listHierarchy = [
        SELECT Id FROM importDataHandler__c WHERE Rate_Analysis__c = :importBatchId
    ];
    
    if (!listHierarchy.isEmpty()) {
        delete listHierarchy;
    }
}

}