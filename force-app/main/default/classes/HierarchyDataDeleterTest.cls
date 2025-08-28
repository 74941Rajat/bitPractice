@isTest
public class HierarchyDataDeleterTest {

    @isTest
    static void testDeleteHierarchy_NoConflictingWorkItems() {
        // Create test Rate Analysis record
        Rate_Analysis__c rateAnalysis = new Rate_Analysis__c(Name = 'Test Rate Analysis');
        insert rateAnalysis;

        // Insert related importDataHandler__c records
        List<importDataHandler__c> importDataList = new List<importDataHandler__c>{
            new importDataHandler__c( Rate_Analysis__c = rateAnalysis.Id),
            new importDataHandler__c( Rate_Analysis__c = rateAnalysis.Id)
        };
        insert importDataList;

        Test.startTest();
        // This should succeed and delete importDataHandler__c records and start batch
        HierarchyDataDeleter.deleteHierarchy(rateAnalysis.Id);
        Test.stopTest();

        // Validate importDataHandler__c records deleted
        Integer remaining = [SELECT COUNT() FROM importDataHandler__c WHERE Rate_Analysis__c = :rateAnalysis.Id];
        System.assertEquals(0, remaining, 'Import Data records should be deleted.');
    }

    @isTest
    static void testDeleteHierarchy_WithConflictingWorkItem() {
        // Create Rate Analysis
        Rate_Analysis__c rateAnalysis = new Rate_Analysis__c(Name = 'Test Rate');
        insert rateAnalysis;

        // Create Work Package related to Rate Analysis
        Work_Package__c wp = new Work_Package__c( Rate_Analysis__c = rateAnalysis.Id);
        insert wp;

        // Create Work Item assigned to an Owner and linked to Work Package
        Work_Item__c workItem = new Work_Item__c(
            Work_Package__c = wp.Id,
            OwnerId = UserInfo.getUserId(), // Assign current user as owner
            Quantity__c = 1
        );
        insert workItem;

        Test.startTest();
        try {
            HierarchyDataDeleter.deleteHierarchy(rateAnalysis.Id);
            System.assert(false, 'Expected exception due to assigned Work_Item__c');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage().contains('Deletion blocked'), 'Exception message should indicate deletion is blocked');
        }
        Test.stopTest();
    }
}