public with sharing class RateAnalysisExportController {
    public String rateAnalysisId { get; set; }
    public String rateAnalysisName { get; set; }
    public String relatedTenderName { get; set; }
    public String relatedProjectName { get; set; }

    public Map<String, List<RateAnalysisWrappers.CategoryWrapper>> sectionToCategories { get; set; }

    public RateAnalysisExportController() {
        rateAnalysisId = ApexPages.currentPage().getParameters().get('id');
        loadHeaderInfo();  // ✅ Fetch tender/project names
        loadData();        // ✅ Load tree data
    }

    public void loadData() {
        sectionToCategories = new Map<String, List<RateAnalysisWrappers.CategoryWrapper>>();

        if (String.isNotBlank(rateAnalysisId)) {
            System.debug('📥 Calling getRateAnalysisTree with ID: ' + rateAnalysisId);
            Map<String, Object> data = RateAnalysisTreeController.getRateAnalysisTree(rateAnalysisId);

            if (data == null) {
                System.debug('❌ getRateAnalysisTree returned null!');
                return;
            }

            System.debug('🔁 Keys from returned data: ' + data.keySet());

            Object rawSectionData = data.get('sectionToCategories');
            if (rawSectionData == null) {
                System.debug('❌ sectionToCategories missing in returned map!');
                return;
            }

            String rawJson = JSON.serializePretty(data.get('sectionToCategories'));
            System.debug('🔍 Raw before replace: ' + rawJson);

            String jsonStr = rawJson
                .replaceAll('"ExId__c"', '"exId"')
                .replaceAll('"DExId__c"', '"dExId"')
                .replaceAll('"PExId__c"', '"pExId"')
                .replaceAll('"Amount_of_Item_With_OHP__c"', '"amountWithOHP"');

            sectionToCategories = (Map<String, List<RateAnalysisWrappers.CategoryWrapper>>)
                JSON.deserialize(jsonStr, Map<String, List<RateAnalysisWrappers.CategoryWrapper>>.class);
        }
    }

    // ✅ NEW: Load related tender & project name from Project_Rate_Analysis__c
    private void loadHeaderInfo() {
        if (String.isNotBlank(rateAnalysisId)) {
            try {
                List<Project_Rate_Analysis__c> praList = [
                    SELECT Id,
                           Opportunity_Tender__r.Name,
                           Project__r.Name
                    FROM Project_Rate_Analysis__c
                    WHERE Rate_Analysis__c = :rateAnalysisId
                    LIMIT 1
                ];

                if (!praList.isEmpty()) {
                    Project_Rate_Analysis__c pra = praList[0];
                    relatedTenderName = pra.Opportunity_Tender__r != null ? pra.Opportunity_Tender__r.Name : 'N/A';
                    relatedProjectName = pra.Project__r != null ? pra.Project__r.Name : 'N/A';
                } else {
                    relatedTenderName = 'N/A';
                    relatedProjectName = 'N/A';
                }
            } catch (Exception e) {
                System.debug('⚠️ Error loading header info: ' + e.getMessage());
                relatedTenderName = 'N/A';
                relatedProjectName = 'N/A';
            }
        }
    }

    @AuraEnabled
    public static String getPDFUrl(Id recordId) {
        PageReference pdfPage = Page.RateAnalysisPdfExport;
        pdfPage.getParameters().put('id', recordId);
        return pdfPage.getUrl();
    }

    @AuraEnabled
    public static String getExcelUrl(Id recordId) {
        PageReference excelPage = Page.RateAnalysisExcelExport;
        excelPage.getParameters().put('id', recordId);
        return excelPage.getUrl();
    }
}