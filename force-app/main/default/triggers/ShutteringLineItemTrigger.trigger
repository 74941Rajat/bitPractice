trigger ShutteringLineItemTrigger on Shuttering_Line_Item__c (
    after insert, after update, after delete, after undelete
) {
    Set<Id> shutteringIds = new Set<Id>();

    if (Trigger.isInsert || Trigger.isUpdate || Trigger.isUndelete) {
        for (Shuttering_Line_Item__c sli : Trigger.new) {
            if (sli.Shuttering__c != null) {
                shutteringIds.add(sli.Shuttering__c);
            }
        }
    }
    if (Trigger.isDelete) {
        for (Shuttering_Line_Item__c sli : Trigger.old) {
            if (sli.Shuttering__c != null) {
                shutteringIds.add(sli.Shuttering__c);
            }
        }
    }

    if (shutteringIds.isEmpty()) return;

    // Query all related Line Items for these parents
    List<Shuttering_Line_Item__c> relatedItems = [
        SELECT Id, Shuttering__c, Subtype__c, Items__c, Quantity__c
        FROM Shuttering_Line_Item__c
        WHERE Shuttering__c IN :shutteringIds
    ];

    // Maps for each type
    Map<Id, Decimal> verticleMap = new Map<Id, Decimal>();
    Map<Id, Decimal> horizontalMap = new Map<Id, Decimal>();
    Map<Id, Decimal> ujackMap = new Map<Id, Decimal>();
    Map<Id, Decimal> basejackMap = new Map<Id, Decimal>();
    Map<Id, Decimal> channelsMap = new Map<Id, Decimal>();
    Map<Id, Decimal> secondaryMap = new Map<Id, Decimal>();

    // Special holders for Horizontal Members logic
    Map<Id, Decimal> xMap = new Map<Id, Decimal>();
    Map<Id, Decimal> yMap = new Map<Id, Decimal>();
    Map<Id, Decimal> vertQtyMap = new Map<Id, Decimal>();

    for (Shuttering_Line_Item__c item : relatedItems) {
        Decimal qty = item.Quantity__c != null ? item.Quantity__c : 1;

        if (item.Subtype__c == 'Verticle members') {
            Decimal existing = verticleMap.containsKey(item.Shuttering__c) ? verticleMap.get(item.Shuttering__c) : 1;
            verticleMap.put(item.Shuttering__c, existing * qty);

        } else if (item.Subtype__c == 'Horizontal members') {
            // Separate items by Items__c value
            if (item.Items__c == 'Nos required in plan, X-direction in single line') {
                xMap.put(item.Shuttering__c, qty);
            } else if (item.Items__c == 'Nos required in plan, Y-direction in single line') {
                yMap.put(item.Shuttering__c, qty);
            } else if (item.Items__c == 'Nos required vertical') {
                vertQtyMap.put(item.Shuttering__c, qty);
            }

        } else if (item.Subtype__c == 'U-Jack') {
            Decimal existing = ujackMap.containsKey(item.Shuttering__c) ? ujackMap.get(item.Shuttering__c) : 1;
            ujackMap.put(item.Shuttering__c, existing * qty);

        } else if (item.Subtype__c == 'Base Jack') {
            Decimal existing = basejackMap.containsKey(item.Shuttering__c) ? basejackMap.get(item.Shuttering__c) : 1;
            basejackMap.put(item.Shuttering__c, existing * qty);

        } else if (item.Subtype__c == 'Channels') {
            Decimal existing = channelsMap.containsKey(item.Shuttering__c) ? channelsMap.get(item.Shuttering__c) : 1;
            channelsMap.put(item.Shuttering__c, existing * qty);

        } else if (item.Subtype__c == 'Secondary (Battens)') {
            Decimal existing = secondaryMap.containsKey(item.Shuttering__c) ? secondaryMap.get(item.Shuttering__c) : 1;
            secondaryMap.put(item.Shuttering__c, existing * qty);
        }
    }

    // Now compute the Horizontal Members product per the custom logic
    for (Id sid : shutteringIds) {
        Decimal xVal = xMap.containsKey(sid) ? xMap.get(sid) : 0;
        Decimal yVal = yMap.containsKey(sid) ? yMap.get(sid) : 0;
        Decimal vertVal = vertQtyMap.containsKey(sid) ? vertQtyMap.get(sid) : 0;

        Decimal horizResult = 0;
        if (vertVal > 0) {
            horizResult = ((((xVal - 1) / 2) * ((yVal + 1) / 2)) + (((xVal + 1) / 2) * ((yVal - 1) / 2))) * vertVal;
        }
        horizontalMap.put(sid, horizResult);
    }

    // Prepare updates
    List<Shuttering__c> updates = new List<Shuttering__c>();
    for (Id sid : shutteringIds) {
        Shuttering__c s = new Shuttering__c(Id = sid);
        s.Vertical_Members_Total_nos_required__c = verticleMap.containsKey(sid) ? verticleMap.get(sid) : 0;
        s.Horizontal_Members_Total_nos_required__c = horizontalMap.containsKey(sid) ? horizontalMap.get(sid) : 0;
        s.U_Jack_Total_nos_required__c = ujackMap.containsKey(sid) ? ujackMap.get(sid) : 0;
        s.Base_Jack_Total_nos_required__c = basejackMap.containsKey(sid) ? basejackMap.get(sid) : 0;
        s.Channels_Total_nos_required__c = channelsMap.containsKey(sid) ? channelsMap.get(sid) : 0;
        s.Secondary_Battens_Total_nos_required__c = secondaryMap.containsKey(sid) ? secondaryMap.get(sid) : 0;
        updates.add(s);
    }

    if (!updates.isEmpty()) {
        update updates;
    }
}