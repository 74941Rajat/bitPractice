/**
 * Auto Generated and Deployed by the Declarative Lookup Rollup Summaries Tool package (dlrs)
 **/
@IsTest
private class dlrs_Work_PackageTest
{
    @IsTest
    private static void testTrigger()
    {
        // Force the dlrs_Work_PackageTrigger to be invoked, fails the test if org config or other Apex code prevents this.
        dlrs.RollupService.testHandler(new Work_Package__c());
    }
}