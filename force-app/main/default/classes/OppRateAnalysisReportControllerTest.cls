@isTest
public class OppRateAnalysisReportControllerTest {
    @testSetup
    static void setupData() {
        // Create Opportunity
        Opportunity opp = new Opportunity(
            Name = 'Test Tender',
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30)
        );
        insert opp;

        // Create Project
        Project__c project = new Project__c(Name = 'Test Project');
        insert project;

        // Create Rate Analysis
        Rate_Analysis__c rateAnalysis = new Rate_Analysis__c(
    Name = 'RA-1',
    Rate_Analysis_Type__c = 'Civil' // or another valid picklist value
);


        // Create Project_Rate_Analysis__c
        Project_Rate_Analysis__c pra = new Project_Rate_Analysis__c(
            Opportunity_Tender__c = opp.Id,
            Project__c = project.Id,
            Rate_Analysis__c = rateAnalysis.Id
        );
        insert pra;

        // Create Working_Category_TRN__c records (skip read-only fields)
        List<Working_Category_TRN__c> trnList = new List<Working_Category_TRN__c>{
            new Working_Category_TRN__c(
                Rate_Analysis__c = rateAnalysis.Id,
                Section__c = 'Civil Works',
                Category_on_Tender__c = 'Excavation'
            ),
            new Working_Category_TRN__c(
                Rate_Analysis__c = rateAnalysis.Id,
                Section__c = 'Civil Works',
                Category_on_Tender__c = 'Concrete'
            ),
            new Working_Category_TRN__c(
                Rate_Analysis__c = rateAnalysis.Id,
                Section__c = 'Electrical Works',
                Category_on_Tender__c = 'Wiring'
            )
        };
        insert trnList;
    }

    @isTest
    static void testControllerLoadData() {
        // Get the Opportunity created in setup
        Opportunity opp = [SELECT Id FROM Opportunity WHERE Name = 'Test Tender' LIMIT 1];

        // Simulate URL param for Visualforce page
        Test.setCurrentPageReference(new PageReference('/apex/OpportunityRateAnalysisReportPage'));
        ApexPages.currentPage().getParameters().put('id', opp.Id);

        // Instantiate controller
        OpportunityRateAnalysisReportController controller = new OpportunityRateAnalysisReportController();

        // Assert values
        System.assertNotEquals(null, controller.groupedRateAnalyses, 'Grouped list should not be null');
        System.assert(controller.groupedRateAnalyses.size() > 0, 'There should be at least one group');

        // Use different name than 'group' (reserved)
        OpportunityRateAnalysisReportController.RateAnalysisGroup raGroup = controller.groupedRateAnalyses[0];
        System.assertNotEquals(null, raGroup.tenderName);
        System.assertNotEquals(null, raGroup.projectName);
        System.assert(raGroup.sectionMap.containsKey('Civil Works'), 'Expected Civil Works section');
        System.assertEquals(2, raGroup.sectionMap.get('Civil Works').size(), 'Expected 2 TRNs under Civil Works');
    }
}