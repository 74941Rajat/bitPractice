@isTest
public class RateAnalysisTreeControllerTest {

    @testSetup
    static void setupData() {
        // Step 1: Create a Product
        Product2 prod = new Product2(Name = 'Test Product', IsActive = true);
        insert prod;

        // Step 2: Create a Pricebook (in case required elsewhere)
        Pricebook2 pb = new Pricebook2(Name = 'Standard Pricebook', IsActive = true);
        insert pb;

        // Step 3: Create Opportunity
        Opportunity opp = new Opportunity(
            Name = 'Test Opp',
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30)
        );
        insert opp;

        // Step 4: Create Project
        Project__c project = new Project__c(Name = 'Test Project');
        insert project;

        // Step 5: Create Rate Analysis with required fields
        Rate_Analysis__c rateAnalysis = new Rate_Analysis__c(
    Name = 'Test Rate Analysis',
    Rate_Analysis_Type__c = 'Civil' // ✅ Use actual valid picklist value
);
insert rateAnalysis;


        // Step 6: Link Rate Analysis to Project & Opportunity
        Project_Rate_Analysis__c pra = new Project_Rate_Analysis__c(
            Rate_Analysis__c = rateAnalysis.Id,
            Project__c = project.Id,
            Opportunity_Tender__c = opp.Id
        );
        insert pra;

        // Step 7: Create Category
        Working_Category_TRN__c category = new Working_Category_TRN__c(
            Rate_Analysis__c = rateAnalysis.Id,
            Category_on_Tender__c = 'Category A',
            ExId__c = '1',
            Section__c = 'Section A'
        );
        insert category;

        // Step 8: Create Description
        Work_Description__c description = new Work_Description__c(
            Rate_Analysis__c = rateAnalysis.Id,
            Working_Category_TRN__c = category.Id,
            Work_Descriptions__c = 'Desc A',
            DExId__c = '1.1'
        );
        insert description;

        // Step 9: Create Package
        Work_Package__c pkg = new Work_Package__c(
            Rate_Analysis__c = rateAnalysis.Id,
            Work_Description__c = description.Id,
            Work_Package__c = 'Package A',
            PExId__c = '1.1.1'
        );
        insert pkg;

        // Step 10: Work Item under Package
        Work_Item__c item1 = new Work_Item__c(
            Rate_Analysis__c = rateAnalysis.Id,
            Product__c = prod.Id,
            Quantity__c = 5,
            Rate__c = 100,
            Sale_Rate__c = 120,
            Work_Package__c = pkg.Id
        );
        insert item1;

        // Step 11: Work Item directly under Description
        Work_Item__c item2 = new Work_Item__c(
            Rate_Analysis__c = rateAnalysis.Id,
            Product__c = prod.Id,
            Quantity__c = 2,
            Rate__c = 200,
            Sale_Rate__c = 210,
            Work_Description__c = description.Id
        );
        insert item2;
    }

    @isTest
    static void testGetRateAnalysisTree() {
        Rate_Analysis__c ra = [SELECT Id FROM Rate_Analysis__c LIMIT 1];
        Test.startTest();
        Map<String, Object> result = RateAnalysisTreeController.getRateAnalysisTree(ra.Id);
        Test.stopTest();

        System.assertNotEquals(null, result);
        System.assert(result.containsKey('sectionToCategories'), 'Missing sectionToCategories key');
    }

    @isTest
    static void testGetThreeLevelHierarchy() {
        Rate_Analysis__c ra = [SELECT Id FROM Rate_Analysis__c LIMIT 1];
        Test.startTest();
        Map<String, List<Map<String, Object>>> result = RateAnalysisTreeController.getThreeLevelHierarchy(ra.Id);
        Test.stopTest();

        System.assertNotEquals(null, result);
        System.assert(result.keySet().size() > 0, 'Should return at least one category');
    }
}