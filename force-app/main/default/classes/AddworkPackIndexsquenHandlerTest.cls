@isTest
public class AddworkPackIndexsquenHandlerTest {

    @isTest
    static void testHandleIndex() {
        // Step 1: Create and insert a Rate Analysis record
        Rate_Analysis__c rateAnalysis = new Rate_Analysis__c(Name = 'Test Rate');
        insert rateAnalysis;

        // Step 2: Create and insert a Work Description record
        Work_Description__c workDesc = new Work_Description__c(
         
            Index__c = 10.00,
            Work_Descriptions__c = 'Excavation Work'
        );
        insert workDesc;

        // Step 3: Create and insert an existing Work Package with Index__c
        Work_Package__c existingPackage = new Work_Package__c(
        
            Index__c = 10.1234,
            Rate_Analysis__c = rateAnalysis.Id,
            Work_Description__c = workDesc.Id
        );
        insert existingPackage;

        // Step 4: Create a new Work Package to be handled
        Work_Package__c newPackage = new Work_Package__c(
           
            Rate_Analysis__c = rateAnalysis.Id,
            Work_Description__c = workDesc.Id
        );
        insert newPackage;

        // Step 5: Query new package and call the handler
        List<Work_Package__c> packList = [SELECT Id, Name, Rate_Analysis__c, Work_Description__c FROM Work_Package__c WHERE Name = 'New Package'];
        Set<Id> rateIds = new Set<Id>{rateAnalysis.Id};

        Test.startTest();
        AddworkPackIndexsquenHandler.handleIndex(packList, rateIds);
        Test.stopTest();

        // Step 6: Validate results
        System.assertEquals(10.1235, packList[0].Index__c, 'Index should be incremented by 0.0001 from max existing');
        System.assertEquals('Excavation Work', packList[0].Related_Work_Descriptions__c, 'Related Work Description should be copied');
    }

    @isTest
    static void testHandleIndex_NoExistingIndex() {
        // Step 1: Create Rate Analysis and Work Description with Index__c
        Rate_Analysis__c rateAnalysis = new Rate_Analysis__c(Name = 'Rate Without Existing Package');
        insert rateAnalysis;

        Work_Description__c workDesc = new Work_Description__c(
            
            Index__c = 15.00,
            Work_Descriptions__c = 'Concrete Work'
        );
        insert workDesc;

        // Step 2: Create new Work Package with no existing max index
        Work_Package__c newPackage = new Work_Package__c(
          
            Rate_Analysis__c = rateAnalysis.Id,
            Work_Description__c = workDesc.Id
        );
        insert newPackage;

        List<Work_Package__c> packList = [SELECT Id, Name, Rate_Analysis__c, Work_Description__c FROM Work_Package__c WHERE Name = 'Fresh Package'];
        Set<Id> rateIds = new Set<Id>{rateAnalysis.Id};

        Test.startTest();
        AddworkPackIndexsquenHandler.handleIndex(packList, rateIds);
        Test.stopTest();

        System.assertEquals(15.0001, packList[0].Index__c, 'Index should be 15.0001 from Work_Description__c.Index__c');
        System.assertEquals('Concrete Work', packList[0].Related_Work_Descriptions__c, 'Work description should be set');
    }
}