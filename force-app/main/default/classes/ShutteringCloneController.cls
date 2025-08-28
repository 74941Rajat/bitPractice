public with sharing class ShutteringCloneController {
    @AuraEnabled
    public static Id cloneShutteringRecord(Id shutteringId) {
        if (shutteringId == null) {
            throw new AuraHandledException('No Shuttering record Id was provided.');
        }

        // Fetch main record
        Shuttering__c original = [
            SELECT 
                Name,Accessories_Material_rate_per_sqm__c, Area_sqm__c, Base_jack_Amount__c,
                Base_Jack_Rate__c, Base_Jack_Total_nos_required__c, Base_Jack_Total_nos_with_Buffer__c,
                Breadth__c, Breadth_Wooden_Batten__c, Buffer__c, Channels_Amount__c,
                Channels_Rate__c, Channels_Total_nos_required__c, Channels_Total_nos_with_Buffer__c,
                Height__c, Horizontal_Members_Amount__c, Horizontal_Members_Rate__c,
                Horizontal_Members_Total_nos_required__c, Horizontal_Members_with_Buffer__c,
                Labour_rate_per_sqm__c, Length__c, Length_Wooden_Batten__c, Material_rate_per_sqm__c,
                Nos_of_Repetitions_done__c, Number_of_Months_used__c, //Rate_Analysis__c,
                Total_nos_with_Buffer__c, Secondary_Battens_Rate__c, Secondary_Battens_Total_nos_required__c,
                Secondary_Battens_Total_nos_with_Buffer__c, Total_Amount_for_no_of_Months_Used__c,
                Total_Amount_for_nos_of_repetition_done__c, Total_Amount_of_Wooden_Material__c,
                Total_Amount_Per_Day__c, Total_Amount_Per_Month__c, Total_Days_in_a_Month__c,
                Total_Material_rate_per_sqm__c, Total_rate_material_labour__c,
                U_Jack_Amount__c, U_Jack_Rate__c, U_Jack_Total_nos_required__c, U_Jack_Total_with_Buffer__c,
                Vertical_Members_Amount__c, Vertical_Members_Rate__c, Vertical_Members_Total_nos_required__c,
                Vertical_Members_with_Buffer__c, Wooden_Material_rate_per_sqm__c
            FROM Shuttering__c WHERE Id = :shutteringId LIMIT 1
        ];

        // Clone Shuttering
        Shuttering__c newShuttering = original.clone(false, true, false, false);
        newShuttering.Name = original.Name + ' - Clone'; 
        insert newShuttering;

        // Fetch child Line Items
        List<Shuttering_Line_Item__c> originalLineItems1 = [
            SELECT Id, Constant__c, Items__c, Quantity__c, Shuttering__c, Subtype__c, Type__c
            FROM Shuttering_Line_Item__c 
            WHERE Shuttering__c = :shutteringId
        ];

        List<Shuttering_Line_Item_2__c> originalLineItems2 = [
            SELECT Id, Amount__c, Constant__c, Item__c, Quantity__c, Rate__c, 
                   Shuttering__c, Type__c, Unit_of_Measure__c
            FROM Shuttering_Line_Item_2__c 
            WHERE Shuttering__c = :shutteringId
        ];

        // Line Item 1 Valid Dependencies
        Map<String, Map<String, Set<String>>> validLineItem1Map = new Map<String, Map<String, Set<String>>>{
            'Structural material for formwork' => new Map<String, Set<String>>{
                'Verticle members' => new Set<String>{ 'vertical member size', 'Nos required vertical', 'Nos required in plan, X-direction in single line', 'Nos required in plan, Y-direction in single line' },
                'Horizontal members' => new Set<String>{ 'Horizontal member size', 'Nos required in plan, X-direction in single line', 'Nos required in plan, Y-direction in single line' },
                'U-Jack' => new Set<String>{ 'Nos required in plan, X-direction in single line', 'Nos required in plan, Y-direction in single line' },
                'Base Jack' => new Set<String>{ 'Nos required in plan, X-direction in single line', 'Nos required in plan, Y-direction in single line' },
                'Channels' => new Set<String>{ 'Horizontal member size', 'Nos required in plan, X-direction in single line', 'Nos required in plan, Y-direction in single line' }
            }
        };

        // Line Item 2 Valid Dependencies
        Map<String, Set<String>> validLineItem2Map = new Map<String, Set<String>>{
            'Wooden material for formwork' => new Set<String>{ 'Plywood', 'Wooden Battens Pine/ Silver (For making) Wood' },
            'Accessories' => new Set<String>{ 'Oil -Demoulding Oil Water Based 70Rs/Kg Vasant Chemical', 'Nails', 'Misc', 'Binding Wire' },
            'Labour' => new Set<String>{ 'Labour for shuttering', 'Extra for labour for height' }
        };

        List<Shuttering_Line_Item__c> clonedLineItems1 = new List<Shuttering_Line_Item__c>();
        for (Shuttering_Line_Item__c item : originalLineItems1) {
            if (
                validLineItem1Map.containsKey(item.Type__c) &&
                validLineItem1Map.get(item.Type__c).containsKey(item.Subtype__c) &&
                validLineItem1Map.get(item.Type__c).get(item.Subtype__c).contains(item.Items__c)
            ) {
                Shuttering_Line_Item__c newItem = item.clone(false, true, false, false);
                newItem.Shuttering__c = newShuttering.Id;
                clonedLineItems1.add(newItem);
            }
        }

        List<Shuttering_Line_Item_2__c> clonedLineItems2 = new List<Shuttering_Line_Item_2__c>();
        for (Shuttering_Line_Item_2__c item : originalLineItems2) {
            if (
                validLineItem2Map.containsKey(item.Type__c) &&
                validLineItem2Map.get(item.Type__c).contains(item.Item__c)
            ) {
                Shuttering_Line_Item_2__c newItem = item.clone(false, true, false, false);
                newItem.Shuttering__c = newShuttering.Id;
                clonedLineItems2.add(newItem);
            }
        }

        if (!clonedLineItems1.isEmpty()) insert clonedLineItems1;
        if (!clonedLineItems2.isEmpty()) insert clonedLineItems2;

        return newShuttering.Id;
    }
}