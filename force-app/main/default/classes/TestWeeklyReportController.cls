@isTest
private class TestWeeklyReportController {
 
    @isTest
    static void testWeeklyReportController() {
        // Step 1: Insert test Opportunity
        Opportunity opp = new Opportunity(
            Name = 'Test Opportunity',
            StageName = 'Prospecting',
            CloseDate = System.today().addDays(10),
            Amount = 200000
        );
        insert opp;
 
        // Step 2: Insert Service record (used in lookup Scope_of_Project__c)
        Service__c service = new Service__c(Name = 'Test Service');
        insert service;
 
        // Step 3: Insert Project with Scope_of_Project__c
        Project__c project = new Project__c(
            Name = 'Test Project',
            Project_Location__c = 'Pune',
            Scope_of_Project__c = service.Id
        );
        insert project;
 
        // Step 4: Insert Synopsis
        Synopsis__c syn = new Synopsis__c(
            Name = 'Test Synopsis',
            Date_Time_of_submission__c = System.now()
        );
        insert syn;
 
        // Step 5: Insert Project_Synopsis__c
        Project_Synopsis__c ps = new Project_Synopsis__c(
            Opportunity__c = opp.Id,
            Project__c = project.Id,
            Synopsis__c = syn.Id
        );
        insert ps;
 
        // ✅ Step 6: Insert Project_Service_Consultant__c to populate scope
        Project_Service_Consultant__c psc = new Project_Service_Consultant__c(
            Opportunity__c = opp.Id,
            Scope_of_Project__c = service.Id
        );
        insert psc;
 
        Test.startTest();
 
        // Step 7: Call the controller
        WeeklyReportController controller = new WeeklyReportController();
 
        // Step 8: Validate controller output
        System.assertNotEquals(null, controller.stageToWrapperMap, 'Map should not be null');
        System.assert(controller.stageToWrapperMap.containsKey('Prospecting'), 'Stage Prospecting should exist');
 
        List<WeeklyReportController.WrapperClass> wrappers = controller.stageToWrapperMap.get('Prospecting');
        System.assertNotEquals(null, wrappers, 'Wrapper list should not be null');
        System.assert(wrappers.size() > 0, 'At least one wrapper should exist');
 
        WeeklyReportController.WrapperClass wrap = wrappers[0];
        System.assertEquals('Test Opportunity', wrap.opp.Name, 'Opportunity name mismatch');
        System.assertEquals('Pune', wrap.projectLocation, 'Project location mismatch');
        System.assertEquals('Test Service', wrap.scopeName, 'Scope name mismatch'); // ✅ This will now pass
        System.assertEquals('200000.00', wrap.currentAmount, 'Amount mismatch');
 
        List<Integer> indexList = controller.getWrapperIndexList();
        System.assert(indexList != null && indexList.size() >= 0, 'Index list check');
 
        Test.stopTest();
    }
}