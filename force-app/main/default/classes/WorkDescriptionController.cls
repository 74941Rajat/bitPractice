public class WorkDescriptionController {

    public class WorkDescriptionGroupWrapper {
        @AuraEnabled public String categoryName;
        @AuraEnabled public List<Work_Description__c> descriptions;

        public WorkDescriptionGroupWrapper(String name, List<Work_Description__c> descList) {
            categoryName = name;
            descriptions = descList;
        }
    }

    @AuraEnabled(cacheable=true)
    public static List<WorkDescriptionGroupWrapper> getGroupedDescriptions(Id descId) {
        try {
            List<Work_Description__c> records = [
                SELECT Id,
                       Work_Descriptions__c,
                       Sum_of_Packages_Amt__c,
                       Working_Category_TRN__c,
                       Working_Category_TRN__r.Work_Category__r.Name
                FROM Work_Description__c
                WHERE Rate_Analysis__c = :descId
            ];

            Map<String, List<Work_Description__c>> groupedMap = new Map<String, List<Work_Description__c>>();

            for (Work_Description__c rec : records) {
                String key = rec.Working_Category_TRN__r?.Work_Category__r?.Name ?? 'Uncategorized';
                if (!groupedMap.containsKey(key)) {
                    groupedMap.put(key, new List<Work_Description__c>());
                }
                groupedMap.get(key).add(rec);
            }

            List<WorkDescriptionGroupWrapper> result = new List<WorkDescriptionGroupWrapper>();
            for (String key : groupedMap.keySet()) {
                result.add(new WorkDescriptionGroupWrapper(key, groupedMap.get(key)));
            }

            return result;

        } catch (Exception e) {
            throw new AuraHandledException('Failed to retrieve descriptions: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static void deleteDescription(Id recordId) {
        try {
            delete [SELECT Id FROM Work_Description__c WHERE Id = :recordId LIMIT 1];
        } catch (Exception e) {
            throw new AuraHandledException('Delete failed: ' + e.getMessage());
        }
    }

    @AuraEnabled
    public static void updateDescription(List<Work_Description__c> updatedList) {
        try {
            update updatedList;
        } catch (Exception e) {
            throw new AuraHandledException('Update failed: ' + e.getMessage());
        }
    }
}