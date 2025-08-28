@isTest
public class RateAnalysisExportControllerTest {

    @testSetup
    static void setupTestData() {
        Product2 prod = new Product2(Name = 'Test Product', IsActive = true);
        insert prod;

        Rate_Analysis__c ra = new Rate_Analysis__c(
            Name = 'Test Rate Analysis',
            Rate_Analysis_Type__c = 'Civil'
        );
        insert ra;

        Project__c project = new Project__c(Name = 'Test Project');
        insert project;

        Opportunity opp = new Opportunity(Name = 'Test Opp', StageName = 'Prospecting', CloseDate = Date.today().addDays(15));
        insert opp;

        Project_Rate_Analysis__c pra = new Project_Rate_Analysis__c(
            Rate_Analysis__c = ra.Id,
            Project__c = project.Id,
            Opportunity_Tender__c = opp.Id
        );
        insert pra;

        Working_Category_TRN__c cat = new Working_Category_TRN__c(
            Rate_Analysis__c = ra.Id,
            Category_on_Tender__c = 'Category A',
            ExId__c = '1',
            Section__c = 'Section A'
        );
        insert cat;

        Work_Description__c workDesc = new Work_Description__c( // ✅ changed from 'desc'
            Rate_Analysis__c = ra.Id,
            Work_Descriptions__c = 'Description A',
            DExId__c = '1.1',
            Working_Category_TRN__c = cat.Id
        );
        insert workDesc;

        Work_Package__c pkg = new Work_Package__c(
            Rate_Analysis__c = ra.Id,
            Work_Package__c = 'Package A',
            PExId__c = '1.1.1',
            Work_Description__c = workDesc.Id
        );
        insert pkg;

        Work_Item__c item = new Work_Item__c(
            Rate_Analysis__c = ra.Id,
            Product__c = prod.Id,
            Quantity__c = 10,
            Rate__c = 100,
            Sale_Rate__c = 110,
            Work_Package__c = pkg.Id
        );
        insert item;
    }

    @isTest
    static void testConstructorAndLoadData() {
        Rate_Analysis__c ra = [SELECT Id FROM Rate_Analysis__c LIMIT 1];

        Test.setCurrentPage(Page.RateAnalysisPdfExport);
        ApexPages.currentPage().getParameters().put('id', ra.Id);

        Test.startTest();
        RateAnalysisExportController ctrl = new RateAnalysisExportController();
        Test.stopTest();

        System.assertNotEquals(null, ctrl.sectionToCategories, 'Section map should not be null');
        System.assertEquals('Test Opp', ctrl.relatedTenderName);
        System.assertEquals('Test Project', ctrl.relatedProjectName);
    }

    @isTest
static void testGetPDFUrl() {
    Rate_Analysis__c ra = [SELECT Id FROM Rate_Analysis__c LIMIT 1];
    
    Test.startTest();
    String url = RateAnalysisExportController.getPDFUrl(ra.Id);
    Test.stopTest();

    System.debug('📄 Returned PDF URL: ' + url);
    System.assertNotEquals(null, url, 'PDF URL should not be null');
    System.assert(url.toLowerCase().contains('/apex/rateanalysispdfexport'), 'Should return VF PDF URL');
}

@isTest
static void testGetExcelUrl() {
    Rate_Analysis__c ra = [SELECT Id FROM Rate_Analysis__c LIMIT 1];

    Test.startTest();
    String url = RateAnalysisExportController.getExcelUrl(ra.Id);
    Test.stopTest();

    System.debug('📊 Returned Excel URL: ' + url);
    System.assertNotEquals(null, url, 'Excel URL should not be null');
    System.assert(url.toLowerCase().contains('/apex/rateanalysisexcelexport'), 'Should return VF Excel URL');
}
}