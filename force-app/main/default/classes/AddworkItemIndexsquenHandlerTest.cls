@isTest
public class AddworkItemIndexsquenHandlerTest {

    @isTest
    static void testHandleIndex_WithExistingItems() {
        // Step 1: Create Rate Analysis
        Rate_Analysis__c rate = new Rate_Analysis__c(Name = 'Test Rate');
        insert rate;

        // Step 2: Create Work Package with Index and Related_Work_Descriptions__c
        Work_Package__c pack = new Work_Package__c(
            Index__c = 15.123456,
            Related_Work_Descriptions__c = 'Some Work Desc',
            Rate_Analysis__c = rate.Id
        );
        insert pack;

        // Step 3: Insert existing Work Item
        Work_Item__c existingItem = new Work_Item__c(
         
            Index__c = 15.123457,
            Work_Package__c = pack.Id,
            Rate_Analysis__c = rate.Id
        );
        insert existingItem;

        // Step 4: Prepare a new Work Item
        Work_Item__c newItem = new Work_Item__c(
          
            Work_Package__c = pack.Id,
            Rate_Analysis__c = rate.Id
        );
        List<Work_Item__c> newItemList = new List<Work_Item__c>{ newItem };

        // Step 5: Run the handler
        Test.startTest();
        AddworkItemIndexsquenHandler.handleIndex(newItemList, new Set<Id>{rate.Id});
        Test.stopTest();

        // Step 6: Assert
        System.assertEquals(15.123458, newItemList[0].Index__c, 'Index should be incremented from existing Work_Item index.');
        System.assertEquals('Some Work Desc', newItemList[0].Related_Work_Description__c, 'Related description should be copied from Work Package.');
    }

    @isTest
    static void testHandleIndex_FallbackToPackageIndex() {
        // Step 1: Create Rate Analysis
        Rate_Analysis__c rate = new Rate_Analysis__c(Name = 'Fallback Rate');
        insert rate;

        // Step 2: Create Work Package without Work_Item
        Work_Package__c pack = new Work_Package__c(
           
            Index__c = 20.654321,
            Related_Work_Descriptions__c = 'Fallback Desc',
            Rate_Analysis__c = rate.Id
        );
        insert pack;

        // Step 3: New Work Item
        Work_Item__c newItem = new Work_Item__c(
          
            Work_Package__c = pack.Id,
            Rate_Analysis__c = rate.Id
        );
        List<Work_Item__c> newItemList = new List<Work_Item__c>{ newItem };

        // Step 4: Call handler
        Test.startTest();
        AddworkItemIndexsquenHandler.handleIndex(newItemList, new Set<Id>{rate.Id});
        Test.stopTest();

        // Step 5: Assert fallback logic
        System.assertEquals(20.654322, newItemList[0].Index__c, 'Index should be fallback from Work Package Index.');
        System.assertEquals('Fallback Desc', newItemList[0].Related_Work_Description__c, 'Should inherit related description from Work Package.');
    }
}