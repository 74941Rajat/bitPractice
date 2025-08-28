public with sharing class ExcitingRateAnylisis {
    @AuraEnabled(cacheable=true)
    public static List<Rate_Analysis__c> rateanylisisData(String searchKey) {
        String key = '%' + (searchKey != null ? searchKey : '') + '%';
        return [
            SELECT Id, Name, Stages__c, Rate_Analysis_Type__c, IsMaster__c
            FROM Rate_Analysis__c
            WHERE Name LIKE :key
            LIMIT 100
        ];
    }

    @AuraEnabled
    public static void copySelectedRateAnalysis(Id sourceRateAnalysisId, Id targetRateAnalysisId) {
        RateAnalysisHierarchyCopier.copyHierarchy(sourceRateAnalysisId, targetRateAnalysisId);
    }

    @AuraEnabled(cacheable=true)
public static Boolean hasRelatedData(Id recordId) {
    Integer childCount = [
        SELECT COUNT()
        FROM Work_Package__c
        WHERE Rate_Analysis__c = :recordId
    ];

    // Add other child object checks here if needed

    return childCount > 0;
}

@AuraEnabled(cacheable=true)
public static Boolean hasPriceBook(Id rateAnalysisId) {
    Rate_Analysis__c ra = [SELECT Price_Book__c FROM Rate_Analysis__c WHERE Id = :rateAnalysisId LIMIT 1];
    return ra.Price_Book__c != null;
}

}