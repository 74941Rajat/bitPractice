@isTest
public class CompositeProductControllerTest {

    @testSetup
    static void setupTestData() {
        // Create a Main Product (assumed to be a custom object)
        Product2 mainProduct = new Product2(Name = 'Test Main Product', IsActive = true);
        insert mainProduct;

        // Create Composite Products linked to Main Product
        List<Composite_Product__c> compositeList = new List<Composite_Product__c>{
            new Composite_Product__c(
                Product_Name__c = 'Component 1',
                Quantity__c = 2,
                Base_Rate__c = 50,
                Sale_Rate__c = 60,
           
                Main_Product__c = mainProduct.Id
            ),
            new Composite_Product__c(
                Product_Name__c = 'Component 2',
                Quantity__c = 1,
                Base_Rate__c = 100,
                Sale_Rate__c = 120,
                
                Main_Product__c = mainProduct.Id
            )
        };
        insert compositeList;
    }

    @isTest
    static void testGetCompositeProducts() {
        Product2 mainProduct = [SELECT Id FROM Product2 LIMIT 1];

        Test.startTest();
        List<Composite_Product__c> results = CompositeProductController.getCompositeProducts(mainProduct.Id);
        Test.stopTest();

        System.assertEquals(2, results.size());
        System.assertNotEquals(null, results[0].Product_Name__c);
    }

    @isTest
    static void testDeleteCompositeProduct() {
        Composite_Product__c recordToDelete = [SELECT Id FROM Composite_Product__c LIMIT 1];

        Test.startTest();
        CompositeProductController.deleteCompositeProduct(recordToDelete.Id);
        Test.stopTest();

        // Verify deletion
        List<Composite_Product__c> remaining = [SELECT Id FROM Composite_Product__c WHERE Id = :recordToDelete.Id];
        System.assertEquals(0, remaining.size(), 'The record should be deleted');
    }

    @isTest
    static void testUpdateCompositeProducts() {
        List<Composite_Product__c> composites = [SELECT Id, Quantity__c FROM Composite_Product__c LIMIT 2];
        for (Composite_Product__c cp : composites) {
            cp.Quantity__c = 10;
        }

        Test.startTest();
        CompositeProductController.updateCompositeProducts(composites);
        Test.stopTest();

        // Re-query and verify updates
        List<Composite_Product__c> updated = [SELECT Quantity__c FROM Composite_Product__c WHERE Id IN :composites];
        for (Composite_Product__c cp : updated) {
            System.assertEquals(10, cp.Quantity__c);
        }
    }

    @isTest
    static void testSaveCompositeProducts() {
        Product2 mainProduct = [SELECT Id FROM Product2 LIMIT 1];
        
        List<Composite_Product__c> newComponents = new List<Composite_Product__c>{
            new Composite_Product__c(
                Product_Name__c = 'New Comp',
                Quantity__c = 5,
                Base_Rate__c = 30,
                Sale_Rate__c = 40,
                Main_Product__c = mainProduct.Id
            )
        };

        Test.startTest();
        CompositeProductController.saveCompositeProducts(newComponents);
        Test.stopTest();

        // Verify insertion
        List<Composite_Product__c> inserted = [SELECT Product_Name__c FROM Composite_Product__c WHERE Product_Name__c = 'New Comp'];
        System.assertEquals(1, inserted.size());
    }
}