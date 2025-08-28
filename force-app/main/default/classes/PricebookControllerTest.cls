@isTest
public class PricebookControllerTest {

    @testSetup
    static void setupTestData() {
        // Create Standard Pricebook and make it active
        Pricebook2 standardPB = [SELECT Id FROM Pricebook2 WHERE IsStandard = true LIMIT 1];
        standardPB.IsActive = true;
        update standardPB;

        // Create a custom Pricebook
        Pricebook2 customPB = new Pricebook2(Name = 'Custom Pricebook', IsActive = true);
        insert customPB;

        // Create some Products
        List<Product2> products = new List<Product2>{
            new Product2(Name = 'Test Product A', IsActive = true),
            new Product2(Name = 'Test Product B', IsActive = true)
        };
        insert products;

        // Add PricebookEntries to the custom pricebook
        List<PricebookEntry> entries = new List<PricebookEntry>();
        for (Product2 prod : products) {
            entries.add(new PricebookEntry(
                Pricebook2Id = customPB.Id,
                Product2Id = prod.Id,
                UnitPrice = 100,
                IsActive = true,
                UseStandardPrice = false
            ));
        }
        insert entries;
    }

    @isTest
    static void testGetActivePricebooks() {
        Test.startTest();
        List<Pricebook2> activePBs = PricebookController.getActivePricebooks();
        Test.stopTest();

        System.assertNotEquals(0, activePBs.size(), 'Should return active pricebooks');
        for (Pricebook2 pb : activePBs) {
            System.assertEquals(true, pb.IsActive, 'Pricebook should be active');
        }
    }

    @isTest
    static void testGetProductsByPricebook() {
        Pricebook2 customPB = [SELECT Id FROM Pricebook2 WHERE Name = 'Custom Pricebook' LIMIT 1];

        Test.startTest();
        List<PricebookEntry> entries = PricebookController.getProductsByPricebook(customPB.Id);
        Test.stopTest();

        System.assertEquals(2, entries.size(), 'Should return two active pricebook entries');
        for (PricebookEntry pbe : entries) {
            System.assertNotEquals(null, pbe.Product2Id);
            System.assertNotEquals(null, pbe.UnitPrice);
        }
    }
}