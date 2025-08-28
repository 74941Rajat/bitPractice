@isTest
private class RateAnalysisOHExportControllerTest {
    @isTest
    static void testController() {
        // Step 1: Create dummy Opportunity Tender (related object)
        // Replace 'Name__c' with the actual editable field if needed
        Opportunity opp = new Opportunity(
    Name = 'Test Tender',
    StageName = 'Prospecting',
    CloseDate = Date.today().addDays(30)
);
insert opp;


        // Step 2: Create Project Rate Analysis and link to Opportunity Tender
        Project_Rate_Analysis__c project = new Project_Rate_Analysis__c(
            Opportunity_Tender__c = opp.Id
            // Do not include Name if it's not writeable
        );
        insert project;

        // Step 3: Create Rate Analysis and link Project Rate Analysis
        Rate_Analysis__c rateAnalysis = new Rate_Analysis__c(
            Name = 'Test Rate Analysis',
            Rate_Analysis_Type__c = 'Civil',
            Project_Rate_Analysis__c = project.Id
        );
        insert rateAnalysis;

        // Step 4: Create Overhead Category and Description
        Overhead_Category__c category = new Overhead_Category__c(Name = 'Test Category');
        insert category;

        Overhead_Description__c description = new Overhead_Description__c(Name = 'Test Description');
        insert description;

        // Step 5: Create Overhead Working linked to Rate Analysis
        Overhead_Working__c overhead = new Overhead_Working__c(
            Rate_Analysis__c = rateAnalysis.Id,
            Overhead_Category__c = category.Id,
            Overhead_Description__c = description.Id,
            Quantity__c = 10,
            Number_of_Months__c = 2,
            Rate__c = 100
            // Do not insert Amount__c if it's a formula
        );
        insert overhead;

        // Step 6: Set Page Parameter and Instantiate Controller
        Test.startTest();
        ApexPages.currentPage().getParameters().put('id', rateAnalysis.Id);
        RateAnalysisOHExportController controller = new RateAnalysisOHExportController();
        Test.stopTest();

        // Step 7: Assertions
        System.assertEquals('Test Tender', controller.tenderName);
        System.assertEquals(1, controller.categoryToDescriptions.size());
    }
}