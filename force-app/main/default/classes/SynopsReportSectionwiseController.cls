public without sharing class SynopsReportSectionwiseController {
    public Synopsis__c synopsisRecord { get; set; }
    public List<Checklist_of_Document__c> checklistDocs { get; set; }

    // No-arg constructor for PDF/Excel rendering
    public SynopsReportSectionwiseController() {
        Id synopsisId = ApexPages.currentPage().getParameters().get('id');
        if (synopsisId != null) {
            loadSynopsisRecord(synopsisId);
            
        } else {
            synopsisRecord = new Synopsis__c();
        }
    }

    // Standard controller constructor
    public SynopsReportSectionwiseController(ApexPages.StandardController controller) {
        Id synopsisId = controller.getId();
        if (synopsisId != null) {
            loadSynopsisRecord(synopsisId);
            
        } else {
            synopsisRecord = new Synopsis__c();
        }
    }

    private void loadSynopsisRecord(Id synopsisId) {
        synopsisRecord = [
            SELECT Name, Prebid_Date__c, Prebid_Place__c, Prebid_Time__c, Date_Time_of_submission__c,
                   Documents_to_be_submitted_with_Tender__c, Sealed_tenders_Address_to__c, Mode_Of_submission__c,
                   Construction_period__c, Expected_starting_date__c, Completion_date__c, Mobilisation_Period__c,
                   Special_safety_Requirement_in_Tender__c, Interim_R_A_Payment_Condition__c, Interim_R_A_Bill_Certification_Period__c,
                   Interim_R_A_Bill_submission_Amount__c, Interim_R_A_Bill_submission_Period__c, Final_Bill_Certification_Period__c,
                   Final_Bill_claim_period__c, Final_Bill_Payment_Period__c, Final_Completion_Cetificate__c, Interest_on_delayed_payment__c,
                   Amount_of_EMD__c, Mode_of_EMD__c, Validity_of_EMD__c, Mobilization_Advance__c, Mobilization_conditions__c,
                   Recovery_of_Mobilization_Advance__c, Recovery_of_secure_advance__c, Mobilisation_BG_Points_Format__c,
                   Secured_Material_Advance__c, Performance_BG_Points__c, Performance_Bond__c, Performance_Guarantee__c,
                   Refund_of_security_deposit__c, Security_Deposit__c, Retention__c, Retention_Limit__c, Deduction_of_Retention_Money__c,
                   Release_of_Retention__c, Any_other_penalty__c, Penalty_for_delay__c, L_D__c, Maximum_penalty_limit__c,
                   Interim_Penalty__c, Limit_of_LD_application__c,
                   Opportunity_Tender__c, Opportunity_Tender__r.Name,
                   (SELECT Opportunity__r.Id, Opportunity__r.Name, 
                           Project__r.Name, Project__r.Type_of_Project__c, 
                           Project__r.Scope_of_Project__r.Name, 
                           Project__r.Project_Location__c 
                    FROM Projects_Synopsis__r),
                   (SELECT Item_Name__c, Item_Details__c, Type_of_Item__c 
                    FROM Synopsis_Line_Items__r)
            FROM Synopsis__c
            WHERE Id = :synopsisId
            LIMIT 1
        ];

        // Load related checklist documents
        Set<Id> opportunityIds = new Set<Id>();
        for (Project_Synopsis__c ps : synopsisRecord.Projects_Synopsis__r) {
            if (ps.Opportunity__c != null) {
                opportunityIds.add(ps.Opportunity__c);
            }
        }

        if (!opportunityIds.isEmpty()) {
            checklistDocs = [
                SELECT Document_Name__c, Required__c, Submitted__c, File_Link__c, Opportunity_Tender__c
                FROM Checklist_of_Document__c
                WHERE Opportunity_Tender__c IN :opportunityIds
            ];
        } else {
            checklistDocs = new List<Checklist_of_Document__c>();
        }
    }

    // IST-formatted DateTime for PDF output
    public String getSubmissionDateTimeIST() {
        if (synopsisRecord.Date_Time_of_submission__c != null) {
            DateTime dtIST = synopsisRecord.Date_Time_of_submission__c.addMinutes(330);
            return dtIST.format('EEE MMM dd, yyyy hh:mm a', 'en_US');
        }
        return '';
    }

    // Prebid time as hh:mm AM/PM (no seconds)
public String getPrebidTimeFormatted() {
    if (synopsisRecord.Prebid_Time__c != null) {
        Time prebidTime = synopsisRecord.Prebid_Time__c;

        // Add 5 hours 30 minutes for IST conversion
        Integer newHour = prebidTime.hour() + 5;
        Integer newMinute = prebidTime.minute() + 30;

        // Adjust minutes overflow
        if (newMinute >= 60) {
            newMinute -= 60;
            newHour += 1;
        }

        // Wrap hours if overflow (24-hour format)
        if (newHour >= 24) {
            newHour -= 24;
        }

        // Create adjusted IST time
        Time istTime = Time.newInstance(newHour, newMinute, prebidTime.second(), 0);

        // Format into hh:mm a using today's date
        DateTime dt = DateTime.newInstance(Date.today(), istTime);
        return dt.format('hh:mm a', 'en_US');
    }
    return '';
}



    public List<Checklist_of_Document__c> getAllChecklistDocuments() {
        return checklistDocs;
    }

    public PageReference downloadPdf() {
        PageReference pdfPage = Page.synopsReportSectionwisePDF;
        pdfPage.getParameters().put('id', synopsisRecord.Id);
        pdfPage.setRedirect(true);
        return pdfPage;
    }

    public PageReference downloadExcel() {
        PageReference excelPage = Page.synopsReportExcel;
        excelPage.getParameters().put('id', synopsisRecord.Id);
        excelPage.setRedirect(true);
        return excelPage;
    }
}