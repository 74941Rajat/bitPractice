trigger WorkItemTrigger on Work_Item__c (before insert, before update) {
    // Collect all lookup IDs from Work Items
    Set<Id> workDescriptionIds = new Set<Id>();
    Set<Id> workPackageIds = new Set<Id>();

    for (Work_Item__c wi : Trigger.new) {
        if (wi.Work_Description__c != null) {
            workDescriptionIds.add(wi.Work_Description__c);
        }
        if (wi.Work_Package__c != null) {
            workPackageIds.add(wi.Work_Package__c);
        }
    }

    // Query the related Work Descriptions
    Map<Id, Work_Description__c> workDescMap = new Map<Id, Work_Description__c>(
        [SELECT Id, Work_Descriptions__c FROM Work_Description__c WHERE Id IN :workDescriptionIds]
    );

    // Query the related Work Packages
    Map<Id, Work_Package__c> workPackMap = new Map<Id, Work_Package__c>(
        [SELECT Id, Work_Package__c FROM Work_Package__c WHERE Id IN :workPackageIds]
    );

    // Populate values on Work Items
    for (Work_Item__c wi : Trigger.new) {
        if (wi.Work_Description__c != null && workDescMap.containsKey(wi.Work_Description__c)) {
            wi.Related_Work_Description__c = workDescMap.get(wi.Work_Description__c).Work_Descriptions__c;
        }
        if (wi.Work_Package__c != null && workPackMap.containsKey(wi.Work_Package__c)) {
            wi.Related_Work_Package__c = workPackMap.get(wi.Work_Package__c).Work_Package__c;
        }
    }
}