@isTest
public class Test_SCONTeamJunctionRecordReassign {

    @isTest
    static void testLeadConversionUpdatesJunction() {
        // Step 1: Create a test lead
        Lead testLead = new Lead(
            FirstName = 'SCON',
            LastName = 'TeamTest',
            Company = 'Test Corp',
            Status = 'Open - Not Contacted'
        );
        insert testLead;

        // Step 2: Create related Opportunity_Team__c record
        Opportunity_Team__c oppTeam = new Opportunity_Team__c(
            Lead_Prequalification__c = testLead.Id
            // Don't include Name if it's auto-generated
        );
        insert oppTeam;

        // Step 3: Convert the lead
        Database.LeadConvert leadConvert = new Database.LeadConvert();
        leadConvert.setLeadId(testLead.Id);
        leadConvert.setOpportunityName('Converted Opp - SCON');
        leadConvert.setConvertedStatus('Qualified'); // Make sure this exists in your org

        Database.LeadConvertResult result = Database.convertLead(leadConvert);
        System.assert(result.isSuccess(), 'Lead conversion failed');

        // Step 4: Verify Opportunity_Team__c was updated
        Opportunity_Team__c updatedTeam = [
            SELECT Id, Opportunity_Tender__c, Lead_Prequalification__c
            FROM Opportunity_Team__c
            WHERE Id = :oppTeam.Id
            LIMIT 1
        ];

        System.assertNotEquals(null, updatedTeam.Opportunity_Tender__c, 'Opportunity_Tender__c should be set');
        System.assertEquals(testLead.Id, updatedTeam.Lead_Prequalification__c, 'Lead_Prequalification__c should not be changed');
    }
}