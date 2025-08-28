@isTest
public class HierarchyImportBatchTest {
    @testSetup
    static void setupData() {
        // Create a sample Rate Analysis record
        Rate_Analysis__c rateAnalysis = new Rate_Analysis__c(Name = 'Test Analysis');
        insert rateAnalysis;

        // Create import data for category level (level 1)
        List<importDataHandler__c> importRecords = new List<importDataHandler__c>{
            new importDataHandler__c(
                Id__c = '1',
                Text__c = 'Category 1',
                Sheet_Name__c = 'Sheet A',
                Rate_Analysis__c = rateAnalysis.Id
            ),
            // Description level (level 2)
            new importDataHandler__c(
                Id__c = '1.1',
                Text__c = 'Description 1',
                Unit_of_Measure__c = 'kg',
                Quantity__c = 10,
                Rate_Analysis__c = rateAnalysis.Id
            ),
            // Package level (level 3)
            new importDataHandler__c(
                Id__c = '1.1.1',
                Text__c = 'Package 1',
                Master_Code__c = 'M001',
                Unit_of_Measure__c = 'kg',
                Quantity__c = 5,
                Rate_Analysis__c = rateAnalysis.Id
            )
        };

        insert importRecords;
    }

    @isTest
    static void testHierarchyImportBatch() {
        // Fetch the Rate Analysis record
        Rate_Analysis__c rateAnalysis = [SELECT Id FROM Rate_Analysis__c LIMIT 1];

        // Instantiate the batch
        HierarchyImportBatch batch = new HierarchyImportBatch(rateAnalysis.Id);

        // Execute the batch with a small scope size to ensure multiple execute calls (if needed)
        Test.startTest();
        Database.executeBatch(batch, 2);
        Test.stopTest();

        // Assert Working_Category_TRN__c record created
        List<Working_Category_TRN__c> categories = [
            SELECT Id, ExId__c, Category_on_Tender__c, Section__c
            FROM Working_Category_TRN__c
        ];
        System.assertEquals(1, categories.size(), 'One category should be inserted');
        System.assertEquals('1', categories[0].ExId__c);

        // Assert Work_Description__c record created
        List<Work_Description__c> descriptions = [
            SELECT Id, DExId__c, Work_Descriptions__c, UMO__c, Quantity__c, Working_Category_TRN__c
            FROM Work_Description__c
        ];
        System.assertEquals(1, descriptions.size(), 'One description should be inserted');
        System.assertEquals('1.1', descriptions[0].DExId__c);

        // Assert Work_Package__c record created
        List<Work_Package__c> packages = [
            SELECT Id, PExId__c, Work_Package__c, Master_Code__c, UMO__c, Quantity__c, Work_Description__c
            FROM Work_Package__c
        ];
        System.assertEquals(1, packages.size(), 'One package should be inserted');
        System.assertEquals('1.1.1', packages[0].PExId__c);
    }
}