/**
 * Auto Generated and Deployed by the Declarative Lookup Rollup Summaries Tool package (dlrs)
 **/
@IsTest
private class dlrs_Working_Category_TRNTest
{
    @IsTest
    private static void testTrigger()
    {
        // Force the dlrs_Working_Category_TRNTrigger to be invoked, fails the test if org config or other Apex code prevents this.
        dlrs.RollupService.testHandler(new Working_Category_TRN__c());
    }
}