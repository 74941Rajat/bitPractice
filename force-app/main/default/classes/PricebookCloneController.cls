public with sharing class PricebookCloneController {
    @AuraEnabled
    public static Id clonePricebookWithEntries(Id pricebookId) {
        Pricebook2 originalPB = [SELECT Id, Name, IsActive FROM Pricebook2 WHERE Id = :pricebookId];
        Pricebook2 clonedPB = originalPB.clone(false, false, false, false);
        clonedPB.Name = originalPB.Name + ' - Clone';
        insert clonedPB;
 
        List<PricebookEntry> originalEntries = [SELECT Product2Id, UnitPrice, UseStandardPrice FROM PricebookEntry WHERE Pricebook2Id = :pricebookId AND IsActive = true];
 
        List<PricebookEntry> clonedEntries = new List<PricebookEntry>();
        for (PricebookEntry pbe : originalEntries) {
            clonedEntries.add(new PricebookEntry(
                Pricebook2Id = clonedPB.Id,
                Product2Id = pbe.Product2Id,
                UnitPrice = pbe.UnitPrice,
                UseStandardPrice = pbe.UseStandardPrice,
                IsActive = true
            ));
        }
 
        insert clonedEntries;
        return clonedPB.Id;
    }
}