@isTest
public class AddworkcatIndexsquenHandlerTest {

    @isTest
    static void testHandleIndex_AssignCorrectIndex() {
        // Step 1: Create and insert Rate Analysis
        Rate_Analysis__c rateAnalysis = new Rate_Analysis__c(Name = 'Test Rate', IsCopy__c = false);
        insert rateAnalysis;

        // Step 2: Create and insert existing related records with Index__c
        insert new Working_Category_TRN__c( Category_on_Tender__c = 'New Category3', Rate_Analysis__c = rateAnalysis.Id, Index__c = 20);
        insert new Work_Description__c( Rate_Analysis__c = rateAnalysis.Id, Index__c = 25);
        insert new Work_Package__c( Rate_Analysis__c = rateAnalysis.Id, Index__c = 22);
        insert new Work_Item__c(Rate_Analysis__c = rateAnalysis.Id, Index__c = 27);

        // Step 3: Prepare a new category record for indexing
        Working_Category_TRN__c newCat = new Working_Category_TRN__c(
            Category_on_Tender__c = 'New Category',
            Rate_Analysis__c = rateAnalysis.Id
        );

        List<Working_Category_TRN__c> newCatList = new List<Working_Category_TRN__c>{ newCat };

        // Step 4: Call the handler
        Set<Id> rateIdSet = new Set<Id>{ rateAnalysis.Id };

        Test.startTest();
        AddworkcatIndexsquenHandler.handleIndex(newCatList, rateIdSet);
        Test.stopTest();

        // Step 5: Assert the expected index value (should be 28)
        System.assertEquals(28, newCatList[0].Index__c, 'New Index should be 1 more than the highest (27)');
    }

    @isTest
    static void testHandleIndex_SkipIfIsCopyTrue() {
        // Step 1: Create a copied Rate Analysis
        Rate_Analysis__c copiedRateAnalysis = new Rate_Analysis__c(Name = 'Copied Rate', IsCopy__c = true);
        insert copiedRateAnalysis;

        // Step 2: Create a new category record related to copied analysis
        Working_Category_TRN__c cat = new Working_Category_TRN__c(
            Category_on_Tender__c = 'Category for Copy',
            Rate_Analysis__c = copiedRateAnalysis.Id
        );

        List<Working_Category_TRN__c> catList = new List<Working_Category_TRN__c>{ cat };

        // Step 3: Call the handler
        Set<Id> rateIdSet = new Set<Id>{ copiedRateAnalysis.Id };

        Test.startTest();
        AddworkcatIndexsquenHandler.handleIndex(catList, rateIdSet);
        Test.stopTest();

        // Step 4: Assert index should NOT be set if IsCopy__c = true
        System.assertEquals(null, catList[0].Index__c, 'Index should not be set for copied Rate Analysis');
    }
}