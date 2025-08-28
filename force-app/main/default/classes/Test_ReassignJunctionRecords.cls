@isTest
public class Test_ReassignJunctionRecords {
    
    @isTest
    static void testLeadConversionReassignJunctionRecords() {
        // Step 1: Create a test Lead
        Lead testLead = new Lead(
            FirstName = 'Test',
            LastName = 'Lead',
            Company = 'Test Company',
            Status = 'Open - Not Contacted'
        );
        insert testLead;

        // Step 2: Create related Project_Service_Consultant__c record
        Project_Service_Consultant__c junction = new Project_Service_Consultant__c(
            Lead__c = testLead.Id
            // Don't include Name if it's not writeable
        );
        insert junction;

        // Step 3: Convert the Lead
        Database.LeadConvert leadConvert = new Database.LeadConvert();
        leadConvert.setLeadId(testLead.Id);
        leadConvert.setConvertedStatus('Qualified'); // Make sure this status exists
        leadConvert.setOpportunityName('Test Opportunity');

        Database.LeadConvertResult result = Database.convertLead(leadConvert);
        System.assert(result.isSuccess(), 'Lead conversion failed');

        // Step 4: Verify the junction record now has Opportunity__c populated
        Project_Service_Consultant__c updatedJunction = [
            SELECT Id, Opportunity__c, Lead__c
            FROM Project_Service_Consultant__c
            WHERE Id = :junction.Id
            LIMIT 1
        ];

        System.assertNotEquals(null, updatedJunction.Opportunity__c, 'Opportunity__c was not updated');
        System.assertEquals(testLead.Id, updatedJunction.Lead__c, 'Lead__c should not be cleared');
    }
}