public without sharing class WeeklyReportController {

    public Map<String, List<WrapperClass>> stageToWrapperMap { get; set; }
    public List<String> stageNames { get; set; }

    public WeeklyReportController() {
        loadSynopsisRecords();
    }

    private void loadSynopsisRecords() {
        List<Opportunity> oppRecords = [
            SELECT Id, Name, Description, StageName, Amount,
                (SELECT Scope_of_Project__r.Name FROM Projects_Services_Consultants__r),
                (SELECT Id, Synopsis__r.Date_Time_of_submission__c, Synopsis__c, Project__r.Name, Project__r.Project_Location__c FROM Projects_Synopsis__r)
            FROM Opportunity
        ];

        Map<Id, List<OpportunityFieldHistory>> oppHistoryMap = new Map<Id, List<OpportunityFieldHistory>>();
        for (OpportunityFieldHistory hist : [
            SELECT OpportunityId, CreatedDate, OldValue, NewValue
            FROM OpportunityFieldHistory
            WHERE Field = 'Amount'
            ORDER BY CreatedDate ASC
        ]) {
            if (!oppHistoryMap.containsKey(hist.OpportunityId)) {
                oppHistoryMap.put(hist.OpportunityId, new List<OpportunityFieldHistory>());
            }
            oppHistoryMap.get(hist.OpportunityId).add(hist);
        }

        Map<Id, List<Synopsis__History>> synopsisHistoryMap = new Map<Id, List<Synopsis__History>>();
        for (Synopsis__History hist : [
            SELECT ParentId, CreatedDate, OldValue, NewValue
            FROM Synopsis__History
            WHERE Field = 'Date_Time_of_submission__c'
            ORDER BY CreatedDate ASC
        ]) {
            if (!synopsisHistoryMap.containsKey(hist.ParentId)) {
                synopsisHistoryMap.put(hist.ParentId, new List<Synopsis__History>());
            }
            synopsisHistoryMap.get(hist.ParentId).add(hist);
        }

        stageToWrapperMap = new Map<String, List<WrapperClass>>();

        for (Opportunity opp : oppRecords) {
            String scopeNames = '';
            if (opp.Projects_Services_Consultants__r != null) {
                for (Project_Service_Consultant__c psc : opp.Projects_Services_Consultants__r) {
                    if (psc.Scope_of_Project__r != null) {
                        scopeNames += (scopeNames == '' ? '' : ', ') + psc.Scope_of_Project__r.Name;
                    }
                }
            }

            if (opp.Projects_Synopsis__r != null && !opp.Projects_Synopsis__r.isEmpty()) {
                for (Project_Synopsis__c ps : opp.Projects_Synopsis__r) {
                    addWrapperForOpportunity(opp, ps, scopeNames, oppHistoryMap, synopsisHistoryMap);
                }
            } else {
                addWrapperForOpportunity(opp, null, scopeNames, oppHistoryMap, synopsisHistoryMap);
            }
        }

        stageNames = new List<String>(stageToWrapperMap.keySet());
        stageNames.sort();
    }

    private void addWrapperForOpportunity(
        Opportunity opp,
        Project_Synopsis__c ps,
        String scopeNames,
        Map<Id, List<OpportunityFieldHistory>> oppHistoryMap,
        Map<Id, List<Synopsis__History>> synopsisHistoryMap
    ) {
        String stage = opp.StageName != null ? opp.StageName : 'No Stage';
        if (!stageToWrapperMap.containsKey(stage)) {
            stageToWrapperMap.put(stage, new List<WrapperClass>());
        }

        String originalAmount = '';
        if (oppHistoryMap.containsKey(opp.Id) && !oppHistoryMap.get(opp.Id).isEmpty()) {
            OpportunityFieldHistory firstHist = oppHistoryMap.get(opp.Id)[0];
            originalAmount = firstHist.OldValue != null ? String.valueOf(firstHist.OldValue) : String.valueOf(firstHist.NewValue);
        }

        List<String> updatedAmounts = new List<String>();
        if (oppHistoryMap.containsKey(opp.Id)) {
            for (OpportunityFieldHistory hist : oppHistoryMap.get(opp.Id)) {
                if (hist.NewValue != null) {
                    updatedAmounts.add(String.valueOf(hist.NewValue));
                }
            }
        }

        String originalSubmissionDate = '';
        List<String> updatedSubmissionDates = new List<String>();
        if (ps != null && ps.Synopsis__c != null) {
            if (synopsisHistoryMap.containsKey(ps.Synopsis__c) && !synopsisHistoryMap.get(ps.Synopsis__c).isEmpty()) {
                Synopsis__History firstHist = synopsisHistoryMap.get(ps.Synopsis__c)[0];
                Object oldVal = firstHist.OldValue != null ? firstHist.OldValue : firstHist.NewValue;
                if (oldVal != null) {
                    originalSubmissionDate = getSubmissionDateInDDMMYYYY((DateTime)oldVal);
                }
            }

            if (synopsisHistoryMap.containsKey(ps.Synopsis__c)) {
                for (Synopsis__History hist : synopsisHistoryMap.get(ps.Synopsis__c)) {
                    if (hist.NewValue != null) {
                        updatedSubmissionDates.add(getSubmissionDateInDDMMYYYY((DateTime)hist.NewValue));
                    }
                }
            }
        }

        String currentAmount = opp.Amount != null ? String.valueOf(opp.Amount) : '';
        String currentSubmissionDate = (ps != null && ps.Synopsis__r != null && ps.Synopsis__r.Date_Time_of_submission__c != null)
            ? getSubmissionDateInDDMMYYYY(ps.Synopsis__r.Date_Time_of_submission__c)
            : '';

        String projectLocation = (ps != null && ps.Project__r != null) ? String.valueOf(ps.Project__r.Project_Location__c) : '';

        stageToWrapperMap.get(stage).add(
            new WrapperClass(
                opp,
                scopeNames,
                originalAmount,
                updatedAmounts,
                originalSubmissionDate,
                updatedSubmissionDates,
                projectLocation,
                currentAmount,
                currentSubmissionDate
            )
        );
    }

    public String getSubmissionDateInDDMMYYYY(DateTime dt) {
        return dt != null ? dt.format('dd/MM/yyyy', 'en_US') : '';
    }

    public class WrapperClass {
        public Opportunity opp { get; set; }
        public String scopeName { get; set; }
        public String originalAmount { get; set; }
        public List<String> updatedAmounts { get; set; }
        public String originalSubmissionDate { get; set; }
        public List<String> updatedSubmissionDates { get; set; }
        public String projectLocation { get; set; }

        public String currentAmount { get; set; }
        public String currentSubmissionDate { get; set; }

        public WrapperClass(Opportunity opp, String scopeName, String originalAmount,
                            List<String> updatedAmounts, String originalSubmissionDate,
                            List<String> updatedSubmissionDates, String projectLocation,
                            String currentAmount, String currentSubmissionDate) {
            this.opp = opp;
            this.scopeName = scopeName;
            this.originalAmount = originalAmount;
            this.updatedAmounts = updatedAmounts;
            this.originalSubmissionDate = originalSubmissionDate;
            this.updatedSubmissionDates = updatedSubmissionDates;
            this.projectLocation = projectLocation;
            this.currentAmount = currentAmount;
            this.currentSubmissionDate = currentSubmissionDate;
        }
    }

    public List<Integer> getWrapperIndexList() {
        Integer maxSize = 0;
        for (List<WrapperClass> wrapList : stageToWrapperMap.values()) {
            for (WrapperClass wrap : wrapList) {
                Integer size = Math.max(
                    wrap.updatedSubmissionDates != null ? wrap.updatedSubmissionDates.size() : 0,
                    wrap.updatedAmounts != null ? wrap.updatedAmounts.size() : 0
                );
                if (size > maxSize) {
                    maxSize = size;
                }
            }
        }

        List<Integer> indexList = new List<Integer>();
        for (Integer i = 0; i < maxSize; i++) {
            indexList.add(i);
        }
        return indexList;
    }
}