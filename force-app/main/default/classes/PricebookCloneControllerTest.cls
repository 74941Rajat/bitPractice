@isTest
private class PricebookCloneControllerTest {

    @isTest
    static void testClonePricebookWithEntries() {
        // Create a Product
        Product2 prod = new Product2(Name = 'Test Product', IsActive = true);
        insert prod;

        // Create Standard Pricebook entry
        Id standardPBId = Test.getStandardPricebookId();
        PricebookEntry standardEntry = new PricebookEntry(
            Pricebook2Id = standardPBId,
            Product2Id = prod.Id,
            UnitPrice = 100.00,
            IsActive = true,
            UseStandardPrice = false
        );
        insert standardEntry;

        // Create custom Pricebook
        Pricebook2 customPB = new Pricebook2(Name = 'Custom Pricebook', IsActive = true);
        insert customPB;

        // Create PricebookEntry in the custom Pricebook
        PricebookEntry customEntry = new PricebookEntry(
            Pricebook2Id = customPB.Id,
            Product2Id = prod.Id,
            UnitPrice = 150.00,
            IsActive = true,
            UseStandardPrice = false
        );
        insert customEntry;

        // Call the controller method
        Test.startTest();
        Id clonedPBId = PricebookCloneController.clonePricebookWithEntries(customPB.Id);
        Test.stopTest();

        // Verify that the cloned Pricebook exists
        Pricebook2 clonedPB = [SELECT Id, Name, IsActive FROM Pricebook2 WHERE Id = :clonedPBId];
        System.assertEquals(customPB.Name + ' - Clone', clonedPB.Name);
        System.assertEquals(true, clonedPB.IsActive); // By default clone copies field values

        // Verify that PricebookEntries were cloned
        List<PricebookEntry> clonedEntries = [
            SELECT Id, Product2Id, UnitPrice, Pricebook2Id, IsActive 
            FROM PricebookEntry 
            WHERE Pricebook2Id = :clonedPB.Id
        ];
        System.assertEquals(1, clonedEntries.size());
        System.assertEquals(prod.Id, clonedEntries[0].Product2Id);
        System.assertEquals(150.00, clonedEntries[0].UnitPrice);
        System.assertEquals(true, clonedEntries[0].IsActive);
    }
}