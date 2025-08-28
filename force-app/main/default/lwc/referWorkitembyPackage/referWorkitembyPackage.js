import { LightningElement, track } from 'lwc';
import getRateAnalysis from '@salesforce/apex/RateAnalysisController.getRateAnalysis';
import getWorkCategories from '@salesforce/apex/RateAnalysisController.getWorkCategories';
import getWorkDescriptions from '@salesforce/apex/RateAnalysisController.getWorkDescriptions';
import getWorkPackages from '@salesforce/apex/RateAnalysisController.getWorkPackages';
import getWorkItems from '@salesforce/apex/RateAnalysisController.getWorkItems';
import copyData from '@salesforce/apex/RateAnalysisController.copyData';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class ReferWorkItemByPackage extends LightningElement {
    @track showModal = false;
    @track isLoading = false;
    @track currentStep = '1';
    @track searchKeyword = '';

    @track rateAnalysisList = [];
    @track workCategoryList = [];
    @track workDescriptionList = [];
    @track workPackageList = [];
    @track workItemList = [];
    masterCode;

    @track selectedRateId;
    @track selectedWorkCategoryId;
    @track selectedWorkDescriptionId;
    @track selectedWorkPackageId;

    // Step flags
    get isStepOne() { return this.currentStep === '1'; }
    get isStepTwo() { return this.currentStep === '2'; }
    get isStepThree() { return this.currentStep === '3'; }
    get isStepFour() { return this.currentStep === '4'; }
    get isStepFive() { return this.currentStep === '5'; }

    // Button states
    get isEnablePrev() { return this.currentStep !== '1'; }
    get isEnableNext() { return this.currentStep !== '5'; }
    get isEnableFinish() { return this.currentStep === '5'; }
    get isDisableFinish() { return !this.isEnableFinish; } // For disabled binding

    get isCopyButtonDisabled() { return !this.selectedWorkPackageId || this.workItemList.length === 0; }

    // Column definitions
    columnsStep1 = [
        {label:'Id', fieldName: 'Id', type: 'text', sortable: true, cellAttributes: { alignment: 'left' }},
        { label: 'Name', fieldName: 'Name' },
        { label: 'Is Master', fieldName: 'IsMaster__c' }
    ];
    columnsStep2 = [
        {label:'Id', fieldName: 'Id', type: 'text', sortable: true, cellAttributes: { alignment: 'left' }},
        { label: 'External ID', fieldName: 'ExId__c' },
        { label: 'Category on Tender', fieldName: 'Category_on_Tender__c' }
    ];
    columnsStep3 = [
        {label:'Id', fieldName: 'Id', type: 'text', sortable: true, cellAttributes: { alignment: 'left' }},
        { label: 'External ID', fieldName: 'DExId__c' },
        { label: 'Work Description', fieldName: 'Work_Descriptions__c' }
    ];
    columnsStep4 = [
        {label:'Id', fieldName: 'Id', type: 'text', sortable: true, cellAttributes: { alignment: 'left' }},
        { label: 'External ID', fieldName: 'PExId__c' },
        { label: 'Work Package', fieldName: 'Work_Package__c' },
        { label: 'Index', fieldName: 'Index__c', type: 'number', typeAttributes: { minimumFractionDigits: 4, maximumFractionDigits: 4 } }
    ];
    columnsStep5 = [
        {label:'Id', fieldName: 'Id', type: 'text', sortable: true, cellAttributes: { alignment: 'left' }},
        { label: 'Product', fieldName: 'productName' },
        { label: 'Sale Rate', fieldName: 'Sale_Rate__c', type: 'currency' }
    ];

    handleClick() {
        this.showModal = true;
        this.resetState();
        this.fetchDataForCurrentStep(); // Load step 1 data initially
    }

    // Called when search input changes - store keyword but don't fetch yet
    handleSearchChange(event) {
        this.searchKeyword = event.detail?.value || '';
    }

    // Called when user clicks Search button in child
    handleSearch() {
        this.fetchDataForCurrentStep();
    }

    handleRowSelection(event) {
        const selectedRow = event.detail.selectedRows?.[0];
        if (!selectedRow) return;

        switch (this.currentStep) {
            case '1':
                this.selectedRateId = selectedRow.Id;
                break;
            case '2':
                this.selectedWorkCategoryId = selectedRow.Id;
                break;
            case '3':
                this.selectedWorkDescriptionId = selectedRow.Id;
                break;
                case '4':
                    this.selectedWorkPackageId = selectedRow.Id;
                
                    const validFormat = /^[a-zA-Z0-9]+-\d+$/;
                    const indexVal = selectedRow.Index__c;
                    const masterCodeVal = selectedRow.Master_Code__c;
                
                    if (validFormat.test(indexVal) && this.selectedRateId && masterCodeVal) {
                        // Example: masterCodeVal = "RA-123", keep "123"
                        const parts = masterCodeVal.split('-');
                        this.masterCode = parts.length > 1
                            ? `${this.selectedRateId}-${parts[1]}`
                            : `${this.selectedRateId}-${indexVal}`;
                    } else if (!validFormat.test(indexVal) && this.selectedRateId && indexVal !== undefined) {
                        // Format number to 4 decimals if it's a number
                        let formattedIndex = indexVal;
                        if (!isNaN(indexVal)) {
                            formattedIndex = Number(indexVal).toFixed(4);
                        }
                        this.masterCode = `${this.selectedRateId}-${formattedIndex}`;
                    } else {
                        this.masterCode = '';
                        console.warn('Missing selectedRateId, Index__c, or Master_Code__c');
                        this.showToast('Warning', 'Master Code could not be generated. Please check selected values.', 'warning');
                    }
                    break;
                
                
        }
    }

    async fetchDataForCurrentStep() {
        this.isLoading = true;
        try {
            switch (this.currentStep) {
                case '1':
                    this.rateAnalysisList = await getRateAnalysis({ searchKey: this.searchKeyword });
                    break;
                case '2':
                    this.workCategoryList = await getWorkCategories({ rateId: this.selectedRateId, searchKey: this.searchKeyword });
                    break;
                case '3':
                    this.workDescriptionList = await getWorkDescriptions({ workCatId: this.selectedWorkCategoryId, searchKey: this.searchKeyword });
                    break;
                case '4':
                    this.workPackageList = await getWorkPackages({ workDescId: this.selectedWorkDescriptionId, searchKey: this.searchKeyword });
                    break;
                case '5':
                    const result = await getWorkItems({ workPkgId: this.selectedWorkPackageId, searchKey: this.searchKeyword });
                    this.workItemList = result.map(item => ({
                        ...item,
                        productName: item.Product__r?.Name || 'N/A'
                    }));
                    break;
            }
        } catch (error) {
            this.handleError(`Failed to load data for step ${this.currentStep}`, error);
        } finally {
            this.isLoading = false;
        }
    }

    handleNext() {
        const step = parseInt(this.currentStep, 10);
        const selected = [this.selectedRateId, this.selectedWorkCategoryId, this.selectedWorkDescriptionId, this.selectedWorkPackageId][step - 1];
        if (selected) {
            this.currentStep = `${step + 1}`;
            this.searchKeyword = '';
            this.fetchDataForCurrentStep();
        } else {
            this.showToast('Error', 'Please select a record before continuing.', 'error');
        }
    }

    handlePrev() {
        const step = parseInt(this.currentStep, 10);
        if (step > 1) {
            this.currentStep = `${step - 1}`;
            this.searchKeyword = '';
            this.fetchDataForCurrentStep();
        }
    }

    handleCancel() {
        this.showModal = false;
        this.resetState();
    }

    async handleFinish() {
        this.isLoading = true;
        try {
            await copyData({ workPackageId: this.selectedWorkPackageId });
            this.showToast('Success', 'Work Package and Items copied successfully.', 'success');
            this.handleCancel();
        } catch (error) {
            this.handleError('Failed to copy data', error);
        } finally {
            this.isLoading = false;
        }
    }

    resetState() {
        this.currentStep = '1';
        this.searchKeyword = '';
        this.rateAnalysisList = [];
        this.workCategoryList = [];
        this.workDescriptionList = [];
        this.workPackageList = [];
        this.workItemList = [];
        this.selectedRateId = null;
        this.selectedWorkCategoryId = null;
        this.selectedWorkDescriptionId = null;
        this.selectedWorkPackageId = null;
        this.masterCode = '';
    }

    handleError(userMessage, error) {
        const message = error?.body?.message || error?.message || String(error);
        console.error(userMessage, error);
        this.showToast('Error', message, 'error');
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }

    handleOnClickStep(event) {
        const targetStep = event.target.value;
        this.currentStep = targetStep;
        this.searchKeyword = '';
        this.fetchDataForCurrentStep();
    }

    get isEnableCancel() {
        return true;
    }

    handleCopyMasterCode() {
        if (this.masterCode) {
            navigator.clipboard.writeText(this.masterCode)
                .then(() => {
                    this.showToast('Success', 'Master Code copied to clipboard.', 'success');
                })
                .catch(err => {
                    this.handleError('Failed to copy Master Code', err);
                });
        } else {
            this.showToast('Warning', 'No Master Code to copy.', 'warning');
        }
    }
}