import { LightningElement, api, track } from 'lwc';
import getRateAnylisis from '@salesforce/apex/ExcitingRateAnylisis.rateanylisisData';
import copySelectedRateAnalysis from '@salesforce/apex/ExcitingRateAnylisis.copySelectedRateAnalysis';
import hasRelatedData from '@salesforce/apex/ExcitingRateAnylisis.hasRelatedData';
import hasPriceBook from '@salesforce/apex/ExcitingRateAnylisis.hasPriceBook'; // new method to check price book
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { refreshApex } from '@salesforce/apex';

export default class CopyRateAnylisis extends LightningElement {
    @api recordId;
    @track showModal = false;
    @track searchRate = '';
    @track currentStep = '1';
    @track productEntries = [];
    @track selectedSourceId;

    @track isCopyDisabled = false;
    @track isLoading = false;
    @track isCopyButtonDisabled = false;

    isEnablecancel = true;

    columnsStep1 = [
        { label: 'Name', fieldName: 'Name' },
        { label: 'Type', fieldName: 'Rate_Analysis_Type__c' },
        { label: 'Is Master?', fieldName: 'IsMaster__c', type: 'boolean' }
    ];

    connectedCallback() {
        if (this.recordId) {
            hasRelatedData({ recordId: this.recordId })
                .then(result => {
                    this.isCopyDisabled = result;
                })
                .catch(error => {
                    console.error('Error checking related data:', error);
                    this.isCopyDisabled = false;
                });
        }
    }

    async handleClick() {
        try {
            // Check if price book exists for this record
            const hasPB = await hasPriceBook({ rateAnalysisId: this.recordId });
            if (!hasPB) {
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Warning',
                        message: 'Please select the price book first.',
                        variant: 'warning'
                    })
                );
                return; // don't open modal
                
            }
            refreshApex(hasPriceBook);
            // Price book exists, proceed to open modal and load data
            this.showModal = true;
            this.currentStep = '1';
            this.isEnablecancel = true;
            this.loadRateAnalysis();
        } catch (error) {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: error.body ? error.body.message : error.message,
                    variant: 'error'
                })
            );
        }
    }

    loadRateAnalysis() {
        getRateAnylisis({ searchKey: this.searchRate })
            .then(result => {
                this.productEntries = result;
            })
            .catch(error => {
                this.productEntries = [];
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Error loading Rate Analysis',
                    message: error.body ? error.body.message : error.message,
                    variant: 'error'
                }));
            });
    }

    handleclose() {
        this.showModal = false;
    }

    handlerateSearch(event) {
        this.searchRate = event.target.value;
        this.loadRateAnalysis();
    }

    handleRowSelection(event) {
        const selectedRows = event.detail.selectedRows;
        this.selectedSourceId = selectedRows.length > 0 ? selectedRows[0].Id : null;
    }

    handleonclickstep(event) {
        this.currentStep = event.target.value;
    }

    get isStepOne() {
        return this.currentStep === '1';
    }

    get isStepTwo() {
        return this.currentStep === '2';
    }

    get isEnablenext() {
        return this.currentStep === '1';
    }

    get isEnablePrev() {
        return this.currentStep === '2';
    }

    get isEnablefinish() {
        return this.currentStep === '2';
    }

    handlecancel() {
        this.showModal = false;
    }

    handleCancelx() {
        this.showModal = false;
    }

    handlenext() {
        if (this.currentStep === '1') {
            this.currentStep = '2';
            this.isEnablecancel = false;
        }
    }

    handlePrev() {
        if (this.currentStep === '2') {
            this.currentStep = '1';
            this.isEnablecancel = true;
        }
    }

    handlefinish() {
        if (!this.selectedSourceId) {
            this.dispatchEvent(new ShowToastEvent({
                title: 'No Selection',
                message: 'Please select a Rate Analysis to copy.',
                variant: 'warning'
            }));
            return;
        }

        this.isLoading = true;
        this.isCopyButtonDisabled = true;

        copySelectedRateAnalysis({
            sourceRateAnalysisId: this.selectedSourceId,
            targetRateAnalysisId: this.recordId
        })
            .then(() => {
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Success',
                    message: 'Rate Analysis copied successfully.',
                    variant: 'success'
                }));
                window.setTimeout(() => {
                    window.location.reload();
                }, 500);
                this.showModal = false;
                refreshApex(this.productEntries);
            })
            .catch(error => {
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Error',
                    message: error.body ? error.body.message : error.message,
                    variant: 'error'
                }));
                this.isCopyButtonDisabled = false;
            })
            .finally(() => {
                this.isLoading = false;
            });
    }
}