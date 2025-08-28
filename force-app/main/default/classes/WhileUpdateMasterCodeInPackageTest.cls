@isTest
public class WhileUpdateMasterCodeInPackageTest {

    @isTest
    static void testMasterCodeUpdateLogic() {
        // Step 1: Create a Price Book
        Pricebook2 pb = new Pricebook2(Name = 'Test PB', IsActive = true);
        insert pb;

        // Step 2: Create a Product
        Product2 prod = new Product2(Name = 'Test Product', ProductCode = 'TP001', IsActive = true);
        insert prod;

        // Step 3: Create PricebookEntry
        PricebookEntry pbe = new PricebookEntry(
            Pricebook2Id = pb.Id,
            Product2Id = prod.Id,
            UnitPrice = 500,
            IsActive = true
        );
        insert pbe;

        // Step 4: Create Rate Analysis
        Rate_Analysis__c ra1 = new Rate_Analysis__c(Name = 'Existing RA', Price_Book__c = pb.Id);
        insert ra1;

        Rate_Analysis__c ra2 = new Rate_Analysis__c(Name = 'Target RA', Price_Book__c = pb.Id);
        insert ra2;

        // Step 5: Create Source Work_Package__c (which has a Master_Code to copy from)
        Work_Package__c sourcePackage = new Work_Package__c(
       
            Rate_Analysis__c = ra1.Id,
            Index__c = 101.00
        );
        insert sourcePackage;

        // Step 6: Create Work_Item__c under the source package
        Work_Item__c sourceItem = new Work_Item__c(
            
            Product__c = prod.Id,
            Quantity__c = 10,
            Rate__c = 500,
            Rate_Analysis__c = ra1.Id,
            Work_Package__c = sourcePackage.Id
        );
        insert sourceItem;

        // Step 7: Create Target Work_Package__c
        Work_Package__c targetPackage = new Work_Package__c(
            
            Rate_Analysis__c = ra2.Id
        );
        insert targetPackage;

        // Step 8: Update Master_Code__c to trigger logic (format = SourceRateAnalysisId-Index)
        targetPackage.Master_Code__c = ra1.Id + '-101.00';

        Test.startTest();
        update targetPackage;
        Test.stopTest();

        // Step 9: Validate results
        List<Work_Item__c> insertedItems = [
            SELECT Id, Product__c, Quantity__c, Rate__c, Rate_Analysis__c, Work_Package__c 
            FROM Work_Item__c 
            WHERE Work_Package__c = :targetPackage.Id
        ];

        System.assertEquals(1, insertedItems.size(), 'One work item should be inserted for the target package.');
        System.assertEquals(prod.Id, insertedItems[0].Product__c, 'Product should match the original.');
        System.assertEquals(10, insertedItems[0].Quantity__c, 'Quantity should be copied.');
        System.assertEquals(500, insertedItems[0].Rate__c, 'Rate should be copied.');
        System.assertEquals(ra2.Id, insertedItems[0].Rate_Analysis__c, 'Rate Analysis should be updated to target.');
    }
}