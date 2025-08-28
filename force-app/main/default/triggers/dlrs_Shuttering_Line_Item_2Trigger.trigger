/**
 * Auto Generated and Deployed by the Declarative Lookup Rollup Summaries Tool package (dlrs)
 **/
trigger dlrs_Shuttering_Line_Item_2Trigger on Shuttering_Line_Item_2__c
    (before delete, before insert, before update, after delete, after insert, after undelete, after update)
{
    dlrs.RollupService.triggerHandler(Shuttering_Line_Item_2__c.SObjectType);
}