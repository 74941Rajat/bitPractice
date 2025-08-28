@isTest
public class PreventLeadConversionDOCRequiredTest {
   
    @isTest
    static void testPreventConversionWhenDocsMissing() {
        // Step 1: Create a Lead
        Lead testLead = new Lead(
            FirstName = 'Check',
            LastName = 'Docs',
            Company = 'Test Co',
            Status = 'Open - Not Contacted'
        );
        insert testLead;

        // Step 2: Add a required Checklist_of_Document__c record (not submitted)
        Checklist_of_Document__c checklist = new Checklist_of_Document__c(
            Lead_Prequalification__c = testLead.Id,
            Required__c = true,
            Submitted__c = false
        );
        insert checklist;

        // Step 3: Try converting the Lead — expect it to fail
        Test.startTest();
        Database.LeadConvert lc = new Database.LeadConvert();
        lc.setLeadId(testLead.Id);
        lc.setOpportunityName('Test Opp');
        lc.setConvertedStatus('Qualified'); // Ensure this status exists

        Database.LeadConvertResult lcr = Database.convertLead(lc, false); // Set opt_allOrNone to false
        Test.stopTest();

        // Step 4: Assert conversion failed
        System.assertEquals(false, lcr.isSuccess(), 'Conversion should fail when required docs are not submitted');
    }

    @isTest
    static void testAllowConversionWhenDocsSubmitted() {
        // Step 1: Create a Lead
        Lead testLead = new Lead(
            FirstName = 'All',
            LastName = 'DocsIn',
            Company = 'Test Co',
            Status = 'Open - Not Contacted'
        );
        insert testLead;

        // Step 2: Add a required Checklist_of_Document__c that is submitted
        Checklist_of_Document__c checklist = new Checklist_of_Document__c(
            Lead_Prequalification__c = testLead.Id,
            Required__c = true,
            Submitted__c = true
        );
        insert checklist;

        // Step 3: Try converting the Lead — should succeed
        Test.startTest();
        Database.LeadConvert lc = new Database.LeadConvert();
        lc.setLeadId(testLead.Id);
        lc.setOpportunityName('Approved Opp');
        lc.setConvertedStatus('Qualified'); // Ensure this status exists

        Database.LeadConvertResult lcr = Database.convertLead(lc);
        Test.stopTest();

        // Step 4: Assert success
        System.assertEquals(true, lcr.isSuccess(), 'Conversion should succeed when all required docs are submitted');
    }
}