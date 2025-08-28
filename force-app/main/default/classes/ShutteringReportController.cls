public with sharing class ShutteringReportController {
    public Shuttering__c shuttering { get; set; }
    public List<Shuttering_Line_Item__c> lineItems { get; set; }
    public List<Shuttering_Line_Item_2__c> lineItems2 { get; set; }

    public Map<String, List<Shuttering_Line_Item__c>> groupedLineItems1 { get; set; }
    public Map<String, List<Shuttering_Line_Item_2__c>> groupedLineItems2 { get; set; }
    public List<String> uniqueTypes { get; set; }

    public String shutteringId { get; set; }

    // Calculated properties
    public Decimal verticalMembersTotalWithBuffer { get; private set; }
    public Decimal horizontalMembersTotalWithBuffer { get; private set; }
    public Decimal uJackTotalWithBuffer { get; private set; }
    public Decimal baseJackTotalWithBuffer { get; private set; }
    public Decimal channelsTotalWithBuffer { get; private set; }
    public Decimal secondaryBattensTotalWithBuffer { get; private set; }
    public Decimal woodenMaterialTotalAmount { get; private set; }
    public Decimal accessoriesTotalAmount { get; private set; }
    public Decimal labourTotalAmount { get; private set; }
    public Decimal totalMaterialLabourRate { get; private set; }

    public ShutteringReportController() {
        try {
            shutteringId = ApexPages.currentPage().getParameters().get('id');
            if(String.isBlank(shutteringId)) {
                throw new CustomException('Shuttering ID parameter is missing');
            }
            
            initializeCollections();
            loadShutteringData();
            calculateDerivedValues();
            
        } catch(Exception e) {
            ApexPages.addMessage(new ApexPages.Message(
                ApexPages.Severity.ERROR, 
                'Error initializing report: ' + e.getMessage() + 
                ' Please contact your administrator.'
            ));
            System.debug('Shuttering Report Error: ' + e.getStackTraceString());
        }
    }

    private void initializeCollections() {
        // Initialize with all possible subtypes (from your picklist values)
        groupedLineItems1 = new Map<String, List<Shuttering_Line_Item__c>>{
            'Verticle members' => new List<Shuttering_Line_Item__c>(),
            'Horizontal members' => new List<Shuttering_Line_Item__c>(),
            'U-Jack' => new List<Shuttering_Line_Item__c>(),
            'Base Jack' => new List<Shuttering_Line_Item__c>(),
            'Channels' => new List<Shuttering_Line_Item__c>(),
            'Secondary (Battens)' => new List<Shuttering_Line_Item__c>()
        };
        
        // Initialize with all possible types (from your picklist values)
        groupedLineItems2 = new Map<String, List<Shuttering_Line_Item_2__c>>{
            'Wooden material for formwork' => new List<Shuttering_Line_Item_2__c>(),
            'Accessories' => new List<Shuttering_Line_Item_2__c>(),
            'Labour' => new List<Shuttering_Line_Item_2__c>()
        };
        
        uniqueTypes = new List<String>();
    }

    private void loadShutteringData() {
        // Main shuttering record with all required fields
        shuttering = [
            SELECT Name, Area_sqm__c, Height__c, Breadth__c, Length__c,Number_of_Months_used__c, Material_rate_per_sqm__c, 
                // Vertical Members
                Vertical_Members_Total_nos_required__c, Vertical_Members_with_Buffer__c, 
                Vertical_Members_Rate__c, Vertical_Members_Amount__c,
                // Horizontal Members
                Horizontal_Members_Total_nos_required__c, Horizontal_Members_with_Buffer__c,
                Horizontal_Members_Rate__c, Horizontal_Members_Amount__c,
                // Base Jack
                Base_Jack_Total_nos_required__c, Base_Jack_Total_nos_with_Buffer__c,
                Base_Jack_Rate__c, Base_Jack_Amount__c,
                // U Jack
                U_Jack_Total_nos_required__c, U_Jack_Total_with_Buffer__c,
                U_Jack_Rate__c, U_Jack_Amount__c,
                // Channels
                Channels_Total_nos_required__c, Channels_Total_nos_with_Buffer__c,
                Channels_Rate__c, Channels_Amount__c,
                // Secondary Battens
                Secondary_Battens_Total_nos_required__c, Secondary_Battens_Total_nos_with_Buffer__c,
                Secondary_Battens_Rate__c, Total_nos_with_Buffer__c,
                // Wooden Material
                Length_Wooden_Batten__c, Breadth_Wooden_Batten__c,
                Wooden_Material_rate_per_sqm__c, Total_Amount_of_Wooden_Material__c,
                // Summary Values
                Total_Amount_Per_Day__c, Total_Amount_Per_Month__c,
                Total_Days_in_a_Month__c, Nos_of_Repetitions_done__c,
                Labour_rate_per_sqm__c, Total_Material_rate_per_sqm__c, 
                Total_rate_material_labour__c, Total_Amount_for_no_of_Months_Used__c,
                Total_Amount_for_nos_of_repetition_done__c, Accessories_Material_rate_per_sqm__c,
                Buffer__c
            FROM Shuttering__c
            WHERE Id = :shutteringId
            LIMIT 1
        ];

        // Verify shuttering record was found
        if(shuttering == null) {
            throw new CustomException('No Shuttering record found with ID: ' + shutteringId);
        }

        // Line Items Group 1
        lineItems = [
            SELECT Name, Items__c, Subtype__c, Type__c, Constant__c, Quantity__c
            FROM Shuttering_Line_Item__c
            WHERE Shuttering__c = :shutteringId
            ORDER BY Type__c, Subtype__c, Name
        ];

        // Line Items Group 2
        lineItems2 = [
            SELECT Name, Item__c, Type__c, Unit_of_Measure__c, Constant__c, 
                   Quantity__c, Rate__c, Amount__c
            FROM Shuttering_Line_Item_2__c
            WHERE Shuttering__c = :shutteringId
            ORDER BY Type__c, Name
        ];

        // Group line items
        groupLineItems();
    }

    private void groupLineItems() {
        Set<String> typeSet = new Set<String>();

        // Process Line Items Group 1
        for(Shuttering_Line_Item__c item : lineItems) {
            if(item.Subtype__c != null) {
                String normalizedSubtype = item.Subtype__c.trim();
                if(groupedLineItems1.containsKey(normalizedSubtype)) {
                    groupedLineItems1.get(normalizedSubtype).add(item);
                    if(!typeSet.contains(normalizedSubtype)) {
                        typeSet.add(normalizedSubtype);
                    }
                } else {
                    System.debug('Unexpected Subtype found: ' + normalizedSubtype);
                }
            }
        }
        
        // Process Line Items Group 2
        for(Shuttering_Line_Item_2__c item : lineItems2) {
            if(item.Type__c != null) {
                String normalizedType = item.Type__c.trim();
                if(groupedLineItems2.containsKey(normalizedType)) {
                    groupedLineItems2.get(normalizedType).add(item);
                    if(!typeSet.contains(normalizedType)) {
                        typeSet.add(normalizedType);
                    }
                } else {
                    System.debug('Unexpected Type found: ' + normalizedType);
                }
            }
        }
        
        uniqueTypes = new List<String>(typeSet);
        uniqueTypes.sort();
    }

    private void calculateDerivedValues() {
        try {
            // Calculate totals with buffer
            verticalMembersTotalWithBuffer = calculateWithBuffer(
                shuttering.Vertical_Members_Total_nos_required__c, 
                shuttering.Buffer__c
            );
            
            horizontalMembersTotalWithBuffer = calculateWithBuffer(
                shuttering.Horizontal_Members_Total_nos_required__c, 
                shuttering.Buffer__c
            );
            
            uJackTotalWithBuffer = calculateWithBuffer(
                shuttering.U_Jack_Total_nos_required__c, 
                shuttering.Buffer__c
            );
            
            baseJackTotalWithBuffer = calculateWithBuffer(
                shuttering.Base_Jack_Total_nos_required__c, 
                shuttering.Buffer__c
            );
            
            channelsTotalWithBuffer = calculateWithBuffer(
                shuttering.Channels_Total_nos_required__c, 
                shuttering.Buffer__c
            );
            
            secondaryBattensTotalWithBuffer = calculateWithBuffer(
                shuttering.Secondary_Battens_Total_nos_required__c, 
                shuttering.Buffer__c
            );

            // Calculate section totals
            woodenMaterialTotalAmount = calculateSectionTotal('Wooden material for formwork');
            accessoriesTotalAmount = calculateSectionTotal('Accessories');
            labourTotalAmount = calculateSectionTotal('Labour');
            
            // Calculate combined rate
            totalMaterialLabourRate = (shuttering.Total_Material_rate_per_sqm__c != null ? shuttering.Total_Material_rate_per_sqm__c : 0) + 
                                    (shuttering.Labour_rate_per_sqm__c != null ? shuttering.Labour_rate_per_sqm__c : 0);
            
        } catch(Exception e) {
            System.debug('Calculation Error: ' + e.getMessage());
            ApexPages.addMessage(new ApexPages.Message(
                ApexPages.Severity.WARNING, 
                'Some calculations could not be completed: ' + e.getMessage()
            ));
        }
    }

    private Decimal calculateWithBuffer(Decimal baseValue, Decimal bufferMultiplier) {
        return (baseValue != null && bufferMultiplier != null) ? 
               baseValue * bufferMultiplier : 0;
    }

    private Decimal calculateSectionTotal(String typeName) {
        Decimal total = 0;
        if(groupedLineItems2 != null && groupedLineItems2.containsKey(typeName)) {
            for(Shuttering_Line_Item_2__c item : groupedLineItems2.get(typeName)) {
                if(item.Amount__c != null) {
                    total += item.Amount__c;
                }
            }
        }
        return total;
    }

    // Utility methods for Visualforce page
    public Boolean hasGroupLineItem2(String key) {
        return groupedLineItems2 != null && groupedLineItems2.containsKey(key);
    }

    public Boolean hasGroupLineItem1(String key) {
        return groupedLineItems1 != null && groupedLineItems1.containsKey(key);
    }

    public List<Shuttering_Line_Item__c> getShutteringLineItems() {
        return lineItems != null ? lineItems : new List<Shuttering_Line_Item__c>();
    }

    // Custom exception class
    private class CustomException extends Exception {}
}