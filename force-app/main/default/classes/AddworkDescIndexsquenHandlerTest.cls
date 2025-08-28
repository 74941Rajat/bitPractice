@isTest
public class AddworkDescIndexsquenHandlerTest {

    @isTest
    static void testHandleIndex_WithExistingIndexes() {
        // Step 1: Create Rate Analysis
        Rate_Analysis__c rate = new Rate_Analysis__c(Name = 'Test Rate');
        insert rate;

        // Step 2: Create a Working Category with Index__c
        Working_Category_TRN__c workCat = new Working_Category_TRN__c(
            Category_on_Tender__c = 'Category A',
            Index__c = 10,
            Rate_Analysis__c = rate.Id
        );
        insert workCat;

        // Step 3: Create Work Description with Index__c
        Work_Description__c existingDesc = new Work_Description__c(
            Work_Descriptions__c = 'Desc A',
            Index__c = 10.01,
            Working_Category_TRN__c = workCat.Id,
            Rate_Analysis__c = rate.Id
        );
        insert existingDesc;

        // Step 4: Create Work Package with Index__c linked to the above Work Description
        Work_Package__c existingPack = new Work_Package__c(
            Work_Package__c = 'Pack A',
            Index__c = 10.02,
            Work_Description__c = existingDesc.Id,
            Rate_Analysis__c = rate.Id
        );
        insert existingPack;

        // Step 5: Create a new Work Description to assign index
        Work_Description__c newDesc = new Work_Description__c(
            Work_Descriptions__c = 'Desc New',
            Working_Category_TRN__c = workCat.Id,
            Rate_Analysis__c = rate.Id
        );

        List<Work_Description__c> newDescs = new List<Work_Description__c>{ newDesc };
        Set<Id> rateIdSet = new Set<Id>{ rate.Id };

        Test.startTest();
        AddworkDescIndexsquenHandler.handleIndex(newDescs, rateIdSet);
        Test.stopTest();

        // Expecting new Index__c = wholePartPack + decimalPartDes + 0.01 => 10 + 01 + 0.01 = 10.02
        System.assertEquals(10.02, newDescs[0].Index__c, 'Should calculate index based on Work Package and Work Description indexes.');
    }

    @isTest
    static void testHandleIndex_NoExistingIndexFallbackToCategory() {
        // Step 1: Create Rate Analysis
        Rate_Analysis__c rate = new Rate_Analysis__c(Name = 'Empty Rate');
        insert rate;

        // Step 2: Create Working Category with Index__c
        Working_Category_TRN__c workCat = new Working_Category_TRN__c(
            Category_on_Tender__c = 'Cat Empty',
            Index__c = 25,
            Rate_Analysis__c = rate.Id
        );
        insert workCat;

        // Step 3: No Work Description or Work Package inserted

        // Step 4: New Work Description
        Work_Description__c newDesc = new Work_Description__c(
            Work_Descriptions__c = 'New Desc Fallback',
            Working_Category_TRN__c = workCat.Id,
            Rate_Analysis__c = rate.Id
        );

        List<Work_Description__c> newDescs = new List<Work_Description__c>{ newDesc };
        Set<Id> rateIds = new Set<Id>{ rate.Id };

        Test.startTest();
        AddworkDescIndexsquenHandler.handleIndex(newDescs, rateIds);
        Test.stopTest();

        // Expect fallback: wd.Index__c = workCatIndex + 0.01 => 25 + 0.01 = 25.01
        System.assertEquals(25.01, newDescs[0].Index__c, 'Should fallback to Working Category index when no prior data exists.');
    }
}