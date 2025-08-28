public class RateAnalysisOHExportController {
    public Id rateAnalysisId { get; set; }
    public Map<String, List<Overhead_Working__c>> categoryToDescriptions { get; set; }
    public List<String> categoryOrder { get; set; }
    public Map<String, String> categoryLetterMap { get; set; }
    public String tenderName { get; set; }

    public RateAnalysisOHExportController() {
        rateAnalysisId = ApexPages.currentPage().getParameters().get('id');
        categoryToDescriptions = new Map<String, List<Overhead_Working__c>>();
        categoryOrder = new List<String>();
        categoryLetterMap = new Map<String, String>();

        // Step 1: Get Tender Name
        List<Rate_Analysis__c> raList = [
            SELECT Id, Project_Rate_Analysis__r.Opportunity_Tender__r.Name
            FROM Rate_Analysis__c
            WHERE Id = :rateAnalysisId
            LIMIT 1
        ];

        if (!raList.isEmpty()) {
            tenderName = raList[0].Project_Rate_Analysis__r.Opportunity_Tender__r.Name;
        } else {
            tenderName = 'N/A';
        }

        // Step 2: Get Overhead Data
        List<Overhead_Working__c> overheads = [
            SELECT Overhead_Category__r.Name, Overhead_Description__r.Name, Quantity__c,
                   Number_of_Months__c, Rate__c, Amount__c
            FROM Overhead_Working__c
            WHERE Rate_Analysis__c = :rateAnalysisId
            ORDER BY Overhead_Category__r.Name, Overhead_Description__r.Name
        ];

        // Step 3: Map Data and Track Category Order
        for (Overhead_Working__c oh : overheads) {
            String category = oh.Overhead_Category__r.Name;
            if (!categoryToDescriptions.containsKey(category)) {
                categoryToDescriptions.put(category, new List<Overhead_Working__c>());
                categoryOrder.add(category);
            }
            categoryToDescriptions.get(category).add(oh);
        }

        // Step 4: Assign Letters to Categories
        List<String> letters = new List<String>{ 
            'A','B','C','D','E','F','G','H','I','J',
            'K','L','M','N','O','P','Q','R','S','T',
            'U','V','W','X','Y','Z' 
        };

        for (Integer i = 0; i < categoryOrder.size(); i++) {
            if (i < letters.size()) {
                categoryLetterMap.put(categoryOrder[i], letters[i]);
            } else {
                categoryLetterMap.put(categoryOrder[i], 'Z' + String.valueOf(i)); // fallback
            }
        }
    }
}