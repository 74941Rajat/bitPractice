@isTest
public class WorkItemControllerTest {

    @isTest
    static void testSaveWorkItems() {
        // Prepare test Work_Item__c records
        List<Work_Item__c> testItems = new List<Work_Item__c>{
            new Work_Item__c( Quantity__c = 10),
            new Work_Item__c( Quantity__c = 5)
        };

        Test.startTest();
        WorkItemController.saveWorkItems(testItems);
        Test.stopTest();

        // Assert that the records were inserted
        List<Work_Item__c> inserted = [
            SELECT Id, Name, Quantity__c FROM Work_Item__c WHERE Name IN ('Item 1', 'Item 2')
        ];
        System.assertEquals(2, inserted.size(), 'Two records should be inserted.');
        System.assertEquals(10, inserted[0].Quantity__c);
    }

    @isTest
    static void testSaveWorkItemsEmptyList() {
        // Should not throw an exception or insert anything
        List<Work_Item__c> emptyList = new List<Work_Item__c>();

        Test.startTest();
        WorkItemController.saveWorkItems(emptyList);
        Test.stopTest();

        System.assertEquals(0, [SELECT COUNT() FROM Work_Item__c], 'No records should be inserted.');
    }

    @isTest
    static void testSaveWorkItemsNullList() {
        // Should not throw exception if null is passed
        Test.startTest();
        WorkItemController.saveWorkItems(null);
        Test.stopTest();

        System.assertEquals(0, [SELECT COUNT() FROM Work_Item__c], 'No records should be inserted.');
    }
}