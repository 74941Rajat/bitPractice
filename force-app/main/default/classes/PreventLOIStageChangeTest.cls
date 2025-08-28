@isTest
public class PreventLOIStageChangeTest {
    
    @testSetup
    static void setupTestData() {
        Opportunity opp = new Opportunity(
            Name = 'Test Opportunity',
            StageName = 'Prospecting',
            CloseDate = Date.today().addDays(30)
        );
        insert opp;

        Checklist_of_Document__c doc1 = new Checklist_of_Document__c(
            Opportunity_Tender__c = opp.Id,
            Required__c = true,
            Submitted__c = false
        );

        Checklist_of_Document__c doc2 = new Checklist_of_Document__c(
            Opportunity_Tender__c = opp.Id,
            Required__c = true,
            Submitted__c = true
        );

        insert new List<Checklist_of_Document__c>{doc1, doc2};
    }

    @isTest
    static void testPreventStageChange_LOI_Received() {
        Opportunity opp = [SELECT Id, StageName FROM Opportunity LIMIT 1];
        opp.StageName = 'LOI Received/BOQ Approved';

        Test.startTest();
        try {
            update opp;
            System.assert(false, 'Should fail due to pending docs');
        } catch (DmlException e) {
            System.assert(e.getMessage().contains('must be submitted'), 'Error message missing');
        }
        Test.stopTest();
    }

    @isTest
    static void testPreventStageChange_BOQ_Submitted() {
        Opportunity opp = [SELECT Id, StageName FROM Opportunity LIMIT 1];
        opp.StageName = 'BOQ submitted to customer';

        Test.startTest();
        try {
            update opp;
            System.assert(false, 'Should fail due to pending docs');
        } catch (DmlException e) {
            System.assert(e.getMessage().contains('must be submitted'), 'Error message missing');
        }
        Test.stopTest();
    }

    @isTest
    static void testPreventStageChange_BOQ_Revisions() {
        Opportunity opp = [SELECT Id, StageName FROM Opportunity LIMIT 1];
        opp.StageName = 'BOQ Revisions';

        Test.startTest();
        try {
            update opp;
            System.assert(false, 'Should fail due to pending docs');
        } catch (DmlException e) {
            System.assert(e.getMessage().contains('must be submitted'), 'Error message missing');
        }
        Test.stopTest();
    }

    @isTest
    static void testAllowStageChange_AllDocsSubmitted() {
        Opportunity opp = [SELECT Id, StageName FROM Opportunity LIMIT 1];

        Checklist_of_Document__c doc = [
            SELECT Id FROM Checklist_of_Document__c
            WHERE Opportunity_Tender__c = :opp.Id AND Submitted__c = false LIMIT 1
        ];
        doc.Submitted__c = true;
        update doc;

        opp.StageName = 'BOQ submitted to customer';

        Test.startTest();
        update opp;
        Test.stopTest();

        Opportunity updatedOpp = [SELECT StageName FROM Opportunity WHERE Id = :opp.Id];
        System.assertEquals('BOQ submitted to customer', updatedOpp.StageName);
    }
}