@isTest
private class SynopsReportSectionwiseControllerTest {

    static testMethod void testControllerWithStandardConstructor() {
        // Test data setup
        Opportunity opp = new Opportunity(
            Name = 'Test Opportunity',
            StageName = 'Prospecting',
            CloseDate = Date.today()
        );
        insert opp;

        Project__c project = new Project__c(
            Name = 'Test Project'
        );
        insert project;

        Synopsis__c syn = new Synopsis__c(
            Opportunity_Tender__c = opp.Id,
            Prebid_Date__c = Date.today(),
            Prebid_Time__c = Time.newInstance(10, 30, 0, 0),
            Date_Time_of_submission__c = System.now()
        );
        insert syn;

        Project_Synopsis__c projSyn = new Project_Synopsis__c(
            Opportunity__c = opp.Id,
            Project__c = project.Id,
            Synopsis__c = syn.Id
        );
        insert projSyn;

        Checklist_of_Document__c doc = new Checklist_of_Document__c(
            Opportunity_Tender__c = opp.Id,
            Document_Name__c = 'Tender Form',
            Required__c = true,
            Submitted__c = false,
            File_Link__c = 'http://example.com'
        );
        insert doc;

        Test.startTest();
        ApexPages.StandardController sc = new ApexPages.StandardController(syn);
        SynopsReportSectionwiseController ctrl = new SynopsReportSectionwiseController(sc);

        // Validate formatted outputs
        String istTime = ctrl.getPrebidTimeFormatted();
        System.assertNotEquals(null, istTime);

        String istDateTime = ctrl.getSubmissionDateTimeIST();
        System.assertNotEquals(null, istDateTime);

        List<Checklist_of_Document__c> checklist = ctrl.getAllChecklistDocuments();
        System.assertNotEquals(null, checklist);
        System.assert(!checklist.isEmpty());

        PageReference pdfPage = ctrl.downloadPdf();
        System.assertNotEquals(null, pdfPage);

        PageReference excelPage = ctrl.downloadExcel();
        System.assertNotEquals(null, excelPage);
        Test.stopTest();
    }

    static testMethod void testControllerWithNoArgConstructor() {
        Opportunity opp = new Opportunity(
            Name = 'Opportunity for NoArg Test',
            StageName = 'Qualification',
            CloseDate = Date.today()
        );
        insert opp;

        Project__c project = new Project__c(
            Name = 'Project NoArg'
        );
        insert project;

        Synopsis__c syn = new Synopsis__c(
            Opportunity_Tender__c = opp.Id,
            Prebid_Date__c = Date.today(),
            Prebid_Time__c = Time.newInstance(11, 15, 0, 0),
            Date_Time_of_submission__c = System.now()
        );
        insert syn;

        Project_Synopsis__c projSyn = new Project_Synopsis__c(
            Opportunity__c = opp.Id,
            Project__c = project.Id,
            Synopsis__c = syn.Id
        );
        insert projSyn;

        Checklist_of_Document__c doc = new Checklist_of_Document__c(
            Opportunity_Tender__c = opp.Id,
            Document_Name__c = 'Tender Form',
            Required__c = true,
            Submitted__c = false,
            File_Link__c = 'http://example.com'
        );
        insert doc;

        Test.startTest();
        Test.setCurrentPage(Page.synopsReportSectionwisePDF); // Simulate VF page
        ApexPages.currentPage().getParameters().put('id', syn.Id);

        SynopsReportSectionwiseController ctrl = new SynopsReportSectionwiseController();
        System.assertNotEquals(null, ctrl.synopsisRecord);
        System.assertEquals(syn.Id, ctrl.synopsisRecord.Id);

        String formattedTime = ctrl.getPrebidTimeFormatted();
        System.assertNotEquals(null, formattedTime);

        String formattedDate = ctrl.getSubmissionDateTimeIST();
        System.assertNotEquals(null, formattedDate);

        System.assertNotEquals(null, ctrl.getAllChecklistDocuments());
        Test.stopTest();
    }
}