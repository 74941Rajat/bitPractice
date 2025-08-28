@isTest
public class HierarchyDeleteBatchTest {
    @testSetup
    static void setupTestData() {
        // Create Rate Analysis
        Rate_Analysis__c rateAnalysis = new Rate_Analysis__c(Name = 'Test Rate Analysis');
        insert rateAnalysis;

        // Create Work Category
        Work_Category__c category = new Work_Category__c(
            Name = 'Category A'
        );
        insert category;

        // Create Junction (Working_Category_TRN__c)
        Working_Category_TRN__c junction = new Working_Category_TRN__c(
            ExId__c = '1',
            Category_on_Tender__c = 'Cat A',
            Rate_Analysis__c = rateAnalysis.Id,
            Section__c = 'Sheet A',
            Work_Category__c = category.Id
        );
        insert junction;

        // Create Work Description
        Work_Description__c description = new Work_Description__c(
            DExId__c = '1.1',
            Work_Descriptions__c = 'Work Desc 1',
            Rate_Analysis__c = rateAnalysis.Id,
            UMO__c = 'kg',
            Quantity__c = 10,
            Working_Category_TRN__c = junction.Id
        );
        insert description;

        // Create Work Package
        Work_Package__c packageRec = new Work_Package__c(
            PExId__c = '1.1.1',
            Work_Package__c = 'Package 1',
            Rate_Analysis__c = rateAnalysis.Id,
            Master_Code__c = 'M001',
            UMO__c = 'kg',
            Quantity__c = 5,
            Work_Description__c = description.Id,
            Related_Work_Descriptions__c = description.Work_Descriptions__c
        );
        insert packageRec;
    }

    @isTest
    static void testHierarchyDeleteBatch() {
        // Get Rate Analysis ID
        Rate_Analysis__c rateAnalysis = [SELECT Id FROM Rate_Analysis__c LIMIT 1];

        // Verify data exists before deletion
        System.assertEquals(1, [SELECT COUNT() FROM Work_Package__c WHERE Rate_Analysis__c = :rateAnalysis.Id]);
        System.assertEquals(1, [SELECT COUNT() FROM Work_Description__c WHERE Rate_Analysis__c = :rateAnalysis.Id]);
        System.assertEquals(1, [SELECT COUNT() FROM Working_Category_TRN__c WHERE Rate_Analysis__c = :rateAnalysis.Id]);
        System.assertEquals(1, [SELECT COUNT() FROM Work_Category__c]);

        // Run the delete batch
        Test.startTest();
        Database.executeBatch(new HierarchyDeleteBatch(rateAnalysis.Id), 1);
        Test.stopTest();

        // Assert all related records are deleted
        System.assertEquals(0, [SELECT COUNT() FROM Work_Package__c WHERE Rate_Analysis__c = :rateAnalysis.Id]);
        System.assertEquals(0, [SELECT COUNT() FROM Work_Description__c WHERE Rate_Analysis__c = :rateAnalysis.Id]);
        System.assertEquals(0, [SELECT COUNT() FROM Working_Category_TRN__c WHERE Rate_Analysis__c = :rateAnalysis.Id]);
        System.assertEquals(0, [SELECT COUNT() FROM Work_Category__c], 'Work category should be deleted');
    }
}