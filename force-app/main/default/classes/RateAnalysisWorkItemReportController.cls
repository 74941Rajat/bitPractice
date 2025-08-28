public with sharing class RateAnalysisWorkItemReportController {

    public Id rateAnalysisId { get; set; }

    public Map<String, List<Work_Item__c>> groupedItems { get; set; }

    public Decimal totalMaterialAmount { get; set; }
    public Decimal totalLabourAmount { get; set; }

    public RateAnalysisWorkItemReportController(ApexPages.StandardController controller) {
        this.rateAnalysisId = controller.getId();
        groupedItems = new Map<String, List<Work_Item__c>>();
        totalMaterialAmount = 0;
        totalLabourAmount = 0;

        // ✅ Initialize keys to avoid VF map errors
        groupedItems.put('Material', new List<Work_Item__c>());
        groupedItems.put('Labour', new List<Work_Item__c>());

        if (rateAnalysisId != null) {
            List<Work_Item__c> items = [
                SELECT Id, Product__r.Name, Type__c, UOM__c, Quantity__c, Rate__c, Amount__c
                FROM Work_Item__c
                WHERE Rate_Analysis__c = :rateAnalysisId
                  AND Type__c IN ('Material', 'Labour')
                ORDER BY Type__c, Product__r.Name
            ];

            for (Work_Item__c item : items) {
                String key = item.Type__c;
                groupedItems.get(key).add(item);
            }

            calculateTotals(); // compute totals after grouping
        }
    }

    public List<String> getTypes() {
        return new List<String>(groupedItems.keySet());
    }

    private void calculateTotals() {
        for (Work_Item__c item : groupedItems.get('Material')) {
            if (item.Amount__c != null)
                totalMaterialAmount += item.Amount__c;
        }
        for (Work_Item__c item : groupedItems.get('Labour')) {
            if (item.Amount__c != null)
                totalLabourAmount += item.Amount__c;
        }
    }
}