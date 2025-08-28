public class OpportunityRateAnalysisReportController {
    public Id opportunityId { get; set; }
    public List<RateAnalysisGroup> groupedRateAnalyses { get; set; }

    public OpportunityRateAnalysisReportController() {
        opportunityId = ApexPages.currentPage().getParameters().get('id');
        groupedRateAnalyses = new List<RateAnalysisGroup>();
        loadData();
    }

    public void loadData() {
        // Step 1: Get Project_Rate_Analysis__c records
        List<Project_Rate_Analysis__c> praList = [
            SELECT Id, Opportunity_Tender__r.Name, Project__r.Name,
                   Rate_Analysis__r.Id, Rate_Analysis__r.Name
            FROM Project_Rate_Analysis__c
            WHERE Opportunity_Tender__c = :opportunityId
        ];

        Map<Id, RateAnalysisGroup> raGroupMap = new Map<Id, RateAnalysisGroup>();
        Set<Id> rateAnalysisIds = new Set<Id>();

        for (Project_Rate_Analysis__c pra : praList) {
            if (pra.Rate_Analysis__r != null) {
                Id raId = pra.Rate_Analysis__r.Id;
                rateAnalysisIds.add(raId);

                // Create RateAnalysisGroup if not already present
                if (!raGroupMap.containsKey(raId)) {
                    raGroupMap.put(raId, new RateAnalysisGroup(
                        pra.Opportunity_Tender__r != null ? pra.Opportunity_Tender__r.Name : '',
                        pra.Project__r != null ? pra.Project__r.Name : '',
                        raId,
                        pra.Rate_Analysis__r.Name
                    ));
                }
            }
        }

        // Step 2: Fetch Working_Category_TRN__c records
        List<Working_Category_TRN__c> trns = [
            SELECT Id, Rate_Analysis__c, Section__c, Category_on_Tender__c,
                   Amt_with_OHP__c, sum_of_description_Amt__c
            FROM Working_Category_TRN__c
            WHERE Rate_Analysis__c IN :rateAnalysisIds
            ORDER BY Section__c, Category_on_Tender__c
        ];

        // Step 3: Group TRNs under each Rate Analysis by Section
        for (Working_Category_TRN__c trn : trns) {
            if (raGroupMap.containsKey(trn.Rate_Analysis__c)) {
                raGroupMap.get(trn.Rate_Analysis__c).addTRN(trn);
            }
        }

        // Step 4: Build final list for rendering
        groupedRateAnalyses.addAll(raGroupMap.values());
    }

    // Wrapper class for grouped display
    public class RateAnalysisGroup {
        public String tenderName { get; set; }
        public String projectName { get; set; }
        public String rateAnalysisName { get; set; }
        public Map<String, List<Working_Category_TRN__c>> sectionMap { get; set; }
        public Decimal totalWithOHP { get; set; }
        public Decimal totalWithoutOHP { get; set; }

        public RateAnalysisGroup(String tender, String project, Id raId, String raName) {
            this.tenderName = tender;
            this.projectName = project;
            this.rateAnalysisName = raName;
            this.sectionMap = new Map<String, List<Working_Category_TRN__c>>();
            this.totalWithOHP = 0;
            this.totalWithoutOHP = 0;
        }

        public void addTRN(Working_Category_TRN__c trn) {
            String section = trn.Section__c != null ? trn.Section__c : 'Unspecified';
            if (!sectionMap.containsKey(section)) {
                sectionMap.put(section, new List<Working_Category_TRN__c>());
            }
            sectionMap.get(section).add(trn);

            // ✅ Accumulate totals safely
            if (trn.Amt_with_OHP__c != null) {
                totalWithOHP += trn.Amt_with_OHP__c;
            }
            if (trn.sum_of_description_Amt__c != null) {
                totalWithoutOHP += trn.sum_of_description_Amt__c;
            }
        }
    }
}