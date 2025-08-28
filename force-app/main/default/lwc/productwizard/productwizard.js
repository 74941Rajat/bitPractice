import { LightningElement, wire, api, track } from 'lwc';
import fetchPackages from '@salesforce/apex/WorkPackageController.fetchPackages';
import getPricebooksIds from '@salesforce/apex/WorkPackageController.getPricebooksIds';
import saveWorkItems from '@salesforce/apex/WorkItemController.saveWorkItems';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class Productwizard extends LightningElement {
    @api recordId;
    @track ProductName = '';
    @track currentStep = '1';

    // Pagination
    @track currentPackagePage = 1;
    @track totalPackagePages = 1;
    pageSize = 10;
    allPackages = [];
    @track paginatedPackages = [];

    // Package & Product
    selectedPackageId;
    selectedWorkDescriptionId;
    SelectedPackageIndex;
    @track allProducts = [];
    selectedPricebookId;
    selectedPricebookName;

    // Product Selection
    @track selectedProducts = [];
    @track draftValues = [];

    // Columns
    columnsStep1 = [
    { label: 'Package Name', fieldName: 'Name', sortable: true, wrapText: true },
        { label: 'Work Catgory', fieldName:'Work_Category__c', wrapText: true },
           { label: 'Work Description', fieldName:'Related_Work_Descriptions__c', wrapText: true },
        { label: 'Work Package', fieldName: 'WorkPackageText', sortable: true, wrapText: true }
       
        
    ];

    columns = [
        { label: 'Product Name', fieldName: 'ProductName', type: 'text' },
        { label: 'Base Price', fieldName: 'UnitPrice', type: 'currency' }
    ];

    editColumns = [
        { label: 'Product Name', fieldName: 'ProductName', type: 'text' },
        { label: 'Quantity', fieldName: 'Quantity__c', type: 'number', editable: true },
        { label: 'Base Rate', fieldName: 'Rate__c', type: 'currency' },
        { label: 'Sale Rate', fieldName: 'Sale_Rate__c', type: 'currency', editable: true }
    ];

    // Getters
    get isStepOne() { return this.currentStep === '1'; }
    get isStepTwo() { return this.currentStep === '2'; }
    get isStepThree() { return this.currentStep === '3'; }
    get isEnablenext() { return this.currentStep !== '3'; }
    get isEnablePrev() { return this.currentStep !== '1'; }
    get isEnablefinish() { return this.currentStep === '3'; }
    get isFirstPackagePage() { return this.currentPackagePage === 1; }
    get isLastPackagePage() { return this.currentPackagePage === this.totalPackagePages; }

    // Maintain selection visually in step 2 table
    get selectedProductRowIds() {
        return this.selectedProducts.map(p => p.Id);
    }

    // Navigation
    handleonclickstep(event) {
        this.currentStep = event.target.value;
    }

    handlenext() {
        if (this.currentStep === '1') {
            if (!this.selectedPackageId) {
                this.showToast('Error', 'Please select a package.', 'error');
                return;
            }
            this.currentStep = '2';
            this.ProductName = this.ProductName.trim();
        } else if (this.currentStep === '2') {
            if (!this.selectedPricebookId) {
                this.showToast('Error', 'No Price Book found.', 'error');
                return;
            }
            this.currentStep = '3';
        }
    }

    handlePrev() {
        if (this.currentStep === '3') {
            this.currentStep = '2';
        } else if (this.currentStep === '2') {
            this.currentStep = '1';

            // Clear selected products and related state when going back to Step 1
            this.selectedProducts = [];
            this.draftValues = [];
            this.selectedPricebookId = null;
            this.selectedPricebookName = null;
            this.ProductName = '';
        }
    }

    // Fetch Packages
    @wire(fetchPackages, { recordId: '$recordId' })
    handlePackage({ error, data }) {
        if (data) {
            this.allPackages = data.map(pkg => ({
                ...pkg,
                WorkPackageText: pkg.Work_Package__c || ''
            }));
            this.totalPackagePages = Math.ceil(this.allPackages.length / this.pageSize);
            this.updateDisplayedPackages();
        } else if (error) {
            this.showToast('Error', 'Failed to load packages', 'error');
        }
    }

    updateDisplayedPackages() {
        const start = (this.currentPackagePage - 1) * this.pageSize;
        const end = start + this.pageSize;
        this.paginatedPackages = this.allPackages.slice(start, end);
    }

    handleNextPackagePage() {
        if (this.currentPackagePage < this.totalPackagePages) {
            this.currentPackagePage++;
            this.updateDisplayedPackages();
        }
    }

    handlePreviousPackagePage() {
        if (this.currentPackagePage > 1) {
            this.currentPackagePage--;
            this.updateDisplayedPackages();
        }
    }

    handlePackageRowSelection(event) {
        const selectedRows = event.detail.selectedRows;
        if (selectedRows.length > 1) {
            this.showToast('Error', 'You can only select one package.', 'error');
            return;
        }
        if (selectedRows.length === 1) {
            const selectedRow = selectedRows[0];
            this.selectedPackageId = selectedRow.Id;
            this.SelectedPackageIndex = selectedRow.Index__c;
            this.selectedWorkDescriptionId = selectedRow.Work_Description__c || null;
        } else {
            this.selectedPackageId = null;
            this.selectedWorkDescriptionId = null;
        }
    }

    // Product Search
    searchTimeout;
    searchHandleProduct(event) {
        window.clearTimeout(this.searchTimeout);
        const value = event.target.value;
        this.searchTimeout = setTimeout(() => {
            this.ProductName = value.trim();
        }, 300);
    }

    @wire(getPricebooksIds, { recordId: '$recordId', ProductName: '$ProductName' })
    wiredProducts({ error, data }) {
        if (data && data.length > 0) {
            this.allProducts = data.map(entry => ({
                Id: entry.Product2Id,
                UnitPrice: entry.UnitPrice,
                ProductName: entry.Product2.Name,
                Pricebook2Id: entry.Pricebook2Id
            }));
            this.selectedPricebookId = data[0].Pricebook2Id;
            this.selectedPricebookName = data[0].Pricebook2.Name;
        } else {
            this.allProducts = [];
            this.selectedPricebookId = null;
            this.selectedPricebookName = null;
        }

        if (error) {
            console.error('Error:', error);
            this.showToast('Error', 'Failed to fetch products.', 'error');
        }
    }

    handleProductRowSelection(event) {
        const newSelectedRows = event.detail.selectedRows;
        const newSelectedIds = new Set(newSelectedRows.map(row => row.Id));
        const visibleProductIds = new Set(this.allProducts.map(p => p.Id));

        // 1. Remove deselected items from current visible list
        this.selectedProducts = this.selectedProducts.filter(prod =>
            !visibleProductIds.has(prod.Id) || newSelectedIds.has(prod.Id)
        );

        // 2. Add newly selected items
        newSelectedRows.forEach(row => {
            if (!this.selectedProducts.some(prod => prod.Id === row.Id)) {
                this.selectedProducts.push({
                    Id: row.Id,
                    ProductName: row.ProductName,
                    Quantity__c: 1,
                    Rate__c: row.UnitPrice,
                    Sale_Rate__c: row.UnitPrice
                });
            }
        });
    }

    handleSave(event) {
        const updates = event.detail.draftValues;
        this.selectedProducts = this.selectedProducts.map(prod => {
            const changed = updates.find(update => update.Id === prod.Id);
            return changed ? { ...prod, ...changed } : prod;
        });
        this.draftValues = [];
    }

    handlefinish() {
        if (!this.selectedPackageId || !this.selectedPricebookId || this.selectedProducts.length === 0) {
            this.showToast('Error', 'Please complete all selections.', 'error');
            return;
        }

        const finalSelectedProducts = this.selectedProducts.map(pro => ({
            Price_Book__c: this.selectedPricebookId,
            Product__c: pro.Id,
            Quantity__c: pro.Quantity__c,
            Rate__c: pro.Rate__c,
            Sale_Rate__c: pro.Sale_Rate__c,
            Work_Package__c: this.selectedPackageId,
            Rate_Analysis__c: this.recordId,
            Work_Description__c: this.selectedWorkDescriptionId
        }));

        saveWorkItems({ finalSelectedProducts })
            .then(() => {
                this.showToast('Success', 'Work Items created successfully', 'success');
                this.resetWizard();
                setTimeout(() => window.location.reload(), 2000);
            })
            .catch(error => {
                console.error(error);
                this.showToast('Error', 'Failed to create Work Items.', 'error');
            });
    }

    resetWizard() {
        this.currentStep = '1';
        this.selectedProducts = [];
        this.selectedPackageId = null;
        this.selectedWorkDescriptionId = null;
        this.selectedPricebookId = null;
        this.selectedPricebookName = null;
        this.allProducts = [];
        this.allPackages = [];
        this.paginatedPackages = [];
        this.currentPackagePage = 1;
        this.totalPackagePages = 1;
        this.draftValues = [];
        this.ProductName = '';
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}