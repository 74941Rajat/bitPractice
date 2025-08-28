@isTest
public class importdataByobjectTest {

    @isTest
    static void testImportData() {
        // Create a dummy Rate Analysis record (parent batch)
        Rate_Analysis__c rateAnalysis = new Rate_Analysis__c(Name = 'Test Rate');
        insert rateAnalysis;

        // Prepare dummy import data
        List<importDataHandler__c> importList = new List<importDataHandler__c>{
            new importDataHandler__c( Rate_Analysis__c = rateAnalysis.Id),
            new importDataHandler__c( Rate_Analysis__c = rateAnalysis.Id)
        };

        Test.startTest();
        importdataByobject.importData(importList, rateAnalysis.Id);
        Test.stopTest();

        List<importDataHandler__c> inserted = [
            SELECT Id FROM importDataHandler__c WHERE Rate_Analysis__c = :rateAnalysis.Id
        ];
        System.assertEquals(2, inserted.size(), 'Two records should be inserted');
    }

    @isTest
    static void testImportDataEmptyList() {
        try {
            Test.startTest();
            importdataByobject.importData(new List<importDataHandler__c>(), null);
            Test.stopTest();
            System.assert(false, 'Expected exception for empty import list');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage().contains('No data to import'));
        }
    }

    @isTest
    static void testReclearImportDataHandler() {
        // Insert a test Rate Analysis
        Rate_Analysis__c rateAnalysis = new Rate_Analysis__c(Name = 'Test Clear');
        insert rateAnalysis;

        // Insert related import data
        List<importDataHandler__c> dataToDelete = new List<importDataHandler__c>{
            new importDataHandler__c( Rate_Analysis__c = rateAnalysis.Id),
            new importDataHandler__c( Rate_Analysis__c = rateAnalysis.Id)
        };
        insert dataToDelete;

        // Confirm records exist
        System.assertEquals(2, [
            SELECT COUNT() FROM importDataHandler__c WHERE Rate_Analysis__c = :rateAnalysis.Id
        ]);

        Test.startTest();
        importdataByobject.reclearimportdataHandler(rateAnalysis.Id);
        Test.stopTest();

        System.assertEquals(0, [
            SELECT COUNT() FROM importDataHandler__c WHERE Rate_Analysis__c = :rateAnalysis.Id
        ], 'All records should be deleted');
    }

    // Note: loadCSVData cannot be tested directly unless mocking file upload or using Test.setMock()
    // Here's a placeholder for structure
    @isTest
    static void testLoadCSVData_Invalid() {
        try {
            Test.startTest();
            importdataByobject.loadCSVData(null);
            Test.stopTest();
            System.assert(false, 'Expected exception for null document ID');
        } catch (AuraHandledException e) {
            System.assert(e.getMessage().contains('Document ID cannot be null'));
        }
    }
}